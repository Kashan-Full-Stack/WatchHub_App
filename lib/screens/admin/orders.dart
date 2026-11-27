import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Colors matched to the existing Products admin screen's peach/cream
/// card style. Swap these for your shared AppColors constants if you
/// already have equivalents defined there.
class _AdminColors {
  static const background = Color(0xFFF6F1EA);
  static const card = Color(0xFFFBEEDC);
  static const ink = Color(0xFF3A3A3A);
  static const slate = Color(0xFF7A7A7A);
  static const gold = Color(0xFFE0A93D);
  static const success = Color(0xFF3FAE6B);
  static const danger = Color(0xFFE0503D);
}

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AdminColors.background,
      appBar: AppBar(
        backgroundColor: _AdminColors.background,
        elevation: 0,
        foregroundColor: _AdminColors.ink,
        title: const Text(
          'Orders',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.04), blurRadius: 8),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
                decoration: const InputDecoration(
                  hintText: 'Search by order ID, name, or email...',
                  prefixIcon: Icon(Icons.search),
                  border: InputBorder.none,
                  contentPadding:
                      EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // Admin view — all orders, not filtered by userId.
              // No orderBy on purpose (avoids needing a composite
              // index); sorted client-side below instead.
              stream:
                  FirebaseFirestore.instance.collection('orders').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Could not load orders.\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _AdminColors.slate),
                      ),
                    ),
                  );
                }

                var docs = snapshot.data?.docs ?? [];

                docs = List.from(docs)
                  ..sort((a, b) {
                    final aTime =
                        (a.data() as Map<String, dynamic>)['createdAt'];
                    final bTime =
                        (b.data() as Map<String, dynamic>)['createdAt'];
                    if (aTime is! Timestamp || bTime is! Timestamp) return 0;
                    return bTime.compareTo(aTime);
                  });

                if (_query.isNotEmpty) {
                  docs = docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final id = doc.id.toLowerCase();
                    final name = (data['name'] ?? '').toString().toLowerCase();
                    final email =
                        (data['email'] ?? '').toString().toLowerCase();
                    return id.contains(_query) ||
                        name.contains(_query) ||
                        email.contains(_query);
                  }).toList();
                }

                if (docs.isEmpty) {
                  return Center(
                    child: Text(
                      'No orders found.',
                      style: const TextStyle(color: _AdminColors.slate),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    return _OrderAdminCard(
                      orderId: docs[index].id,
                      data: docs[index].data() as Map<String, dynamic>,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderAdminCard extends StatelessWidget {
  final String orderId;
  final Map<String, dynamic> data;

  const _OrderAdminCard({required this.orderId, required this.data});

  String get _status =>
      (data['status'] as String?)?.toLowerCase() ?? 'processing';

  Color get _statusColor {
    switch (_status) {
      case 'delivered':
        return _AdminColors.success;
      case 'cancelled':
        return _AdminColors.danger;
      default:
        return _AdminColors.gold;
    }
  }

  String get _statusLabel {
    switch (_status) {
      case 'processing':
        return 'Processing';
      case 'shipped':
        return 'Shipped';
      case 'outfordelivery':
      case 'out_for_delivery':
        return 'Out for delivery';
      case 'delivered':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return _status;
    }
  }

  int get _itemCount {
    final items = data['items'];
    if (items is List) {
      return items.fold<int>(0, (sum, item) {
        final qty = (item is Map) ? (item['quantity'] ?? 1) : 1;
        return sum + (qty as num).toInt();
      });
    }
    return 0;
  }

  Future<void> _updateStatus(BuildContext context, String newStatus) async {
    try {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .update({'status': newStatus});
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update status: $e')),
      );
    }
  }

  Future<void> _deleteOrder(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete order?'),
        content: Text('This will permanently delete order #$orderId.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete',
                style: TextStyle(color: _AdminColors.danger)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .delete();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete order: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = data["items"] as List? ?? [];
    // ignore: unused_local_variable
    final productId = items.isNotEmpty ? items.first["productId"] : null;
    final name = (data['name'] as String?) ?? 'Unknown';
    final email = (data['email'] as String?) ?? '';
    final address = (data['shippingAddress'] as String?) ?? '';
    final total = (data['total'] ?? 0).toDouble();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _AdminColors.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection("Product")
                  .doc(
                    ((data["items"] as List).isNotEmpty)
                        ? data["items"][0]["productId"]
                        : "",
                  )
                  .get(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                }

                if (!snapshot.hasData || !snapshot.data!.exists) {
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.image,
                      color: _AdminColors.gold,
                    ),
                  );
                }

                final product = snapshot.data!.data() as Map<String, dynamic>;

                return ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: product["image"] != null &&
                          product["image"].toString().isNotEmpty
                      ? Image.memory(
                          base64Decode(product["image"]),
                          fit: BoxFit.cover,
                        )
                      : Container(
                          color: Colors.white,
                          child: const Icon(
                            Icons.image,
                            color: _AdminColors.gold,
                          ),
                        ),
                );
              },
            ),
          ),
          // Container(
          //   width: 64,
          //   height: 64,
          //   decoration: BoxDecoration(
          //     color: Colors.white,
          //     borderRadius: BorderRadius.circular(12),
          //   ),
          //   child: const Icon(Icons.receipt_long_outlined, color: _AdminColors.gold, size: 28),
          // ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Order #$orderId',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: _AdminColors.ink),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _statusColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _statusLabel,
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: _statusColor),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('Customer: $name',
                    style: const TextStyle(
                        color: _AdminColors.slate, fontSize: 13)),
                if (email.isNotEmpty)
                  Text('Email: $email',
                      style: const TextStyle(
                          color: _AdminColors.slate, fontSize: 13)),
                Text('Items: $_itemCount',
                    style: const TextStyle(
                        color: _AdminColors.slate, fontSize: 13)),
                Text(
                  'Total: \$${total.toStringAsFixed(2)}',
                  style:
                      const TextStyle(color: _AdminColors.slate, fontSize: 13),
                ),
                if (address.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    address,
                    style: const TextStyle(
                        color: _AdminColors.slate, fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: _AdminColors.ink),
            onSelected: (value) {
              if (value == 'delete') {
                _deleteOrder(context);
              } else {
                _updateStatus(context, value);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                  value: 'processing', child: Text('Mark Processing')),
              PopupMenuItem(value: 'shipped', child: Text('Mark Shipped')),
              PopupMenuItem(
                  value: 'out_for_delivery',
                  child: Text('Mark Out for delivery')),
              PopupMenuItem(value: 'delivered', child: Text('Mark Delivered')),
              PopupMenuItem(value: 'cancelled', child: Text('Cancel Order')),
              PopupMenuDivider(),
              PopupMenuItem(
                value: 'delete',
                child: Text('Delete',
                    style: TextStyle(color: _AdminColors.danger)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
