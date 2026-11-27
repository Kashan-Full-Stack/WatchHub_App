import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/empty_state.dart';

class OrderHistoryScreen extends StatelessWidget {
  OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authUser = FirebaseAuth.instance.currentUser;

    if (authUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please login first')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Order History')),
      body: StreamBuilder<QuerySnapshot>(
        // No .orderBy() here on purpose — combining where() + orderBy()
        // on different fields requires a Firestore composite index.
        // Sorting is done client-side below instead, so no index setup
        // is needed.
        stream: FirebaseFirestore.instance
            .collection('orders')
            .where('userId', isEqualTo: authUser.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Could not load your orders.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.slate),
                ),
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          // Sort newest-first client-side (no index required this way).
          final sortedDocs = List<QueryDocumentSnapshot>.from(docs)
            ..sort((a, b) {
              final aData = a.data() as Map<String, dynamic>;
              final bData = b.data() as Map<String, dynamic>;
              final aTime = aData['createdAt'];
              final bTime = bData['createdAt'];
              if (aTime is! Timestamp || bTime is! Timestamp) return 0;
              return bTime.compareTo(aTime); // descending
            });

          if (sortedDocs.isEmpty) {
            return EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No orders yet',
              message: 'Your placed orders will show up here.',
            );
          }

          return ListView.separated(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 20),
            itemCount: sortedDocs.length,
            separatorBuilder: (_, __) => SizedBox(height: 14),
            itemBuilder: (context, index) => _OrderCard(
              orderId: sortedDocs[index].id,
              data: sortedDocs[index].data() as Map<String, dynamic>,
            ),
          );
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final String orderId;
  final Map<String, dynamic> data;

  _OrderCard({required this.orderId, required this.data});

  String get _status =>
      (data['status'] as String?)?.toLowerCase() ?? 'processing';

  // Orders in these states can still be cancelled by the customer.
  bool get _isCancellable =>
      _status == 'processing' ||
      _status == 'shipped' ||
      _status == 'outfordelivery' ||
      _status == 'out_for_delivery';

  Color get _statusColor {
    switch (_status) {
      case 'delivered':
        return AppColors.success;
      case 'cancelled':
        return AppColors.danger;
      default:
        return AppColors.gold;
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

  DateTime? get _placedOn {
    final ts = data['createdAt'];
    if (ts is Timestamp) return ts.toDate();
    return null;
  }

  List<Map<String, dynamic>> get _items {
    final raw = data['items'];
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().toList();
    }
    return [];
  }

  double get _total => (data['total'] ?? 0).toDouble();

  Future<void> _openCancelDialog(BuildContext context) async {
    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return _CancelOrderDialog(
          orderId: orderId,
          orderData: data,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final placedOn = _placedOn;

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Order #$orderId',
                  style: TextStyle(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _statusLabel,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _statusColor),
                ),
              ),
            ],
          ),
          SizedBox(height: 4),
          Text(
            placedOn != null
                ? 'Placed on ${placedOn.day}/${placedOn.month}/${placedOn.year}'
                : 'Placing order...',
            style: TextStyle(color: AppColors.slate, fontSize: 12),
          ),
          if ((data['shippingAddress'] as String?)?.isNotEmpty == true) ...[
            SizedBox(height: 4),
            Text(
              'Shipping to: ${data['shippingAddress']}',
              style: TextStyle(color: AppColors.slate, fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ],
          SizedBox(height: 12),
          ..._items.map(
            (item) {
              final price = (item['price'] ?? 0).toDouble();
              final quantity = item['quantity'] ?? 1;
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: FutureBuilder<DocumentSnapshot>(
                        future: FirebaseFirestore.instance
                            .collection("Product")
                            .doc(item["productId"])
                            .get(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return Container(
                              decoration: BoxDecoration(
                                color: AppColors.charcoalLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Center(
                                child: SizedBox(
                                  width: 15,
                                  height: 15,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                ),
                              ),
                            );
                          }

                          if (!snapshot.hasData || !snapshot.data!.exists) {
                            return Container(
                              decoration: BoxDecoration(
                                color: AppColors.charcoalLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.watch,
                                  color: AppColors.gold, size: 18),
                            );
                          }

                          final product =
                              snapshot.data!.data() as Map<String, dynamic>;

                          if (product["image"] == null ||
                              product["image"].toString().isEmpty) {
                            return Container(
                              decoration: BoxDecoration(
                                color: AppColors.charcoalLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.watch,
                                  color: AppColors.gold, size: 18),
                            );
                          }

                          return ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              base64Decode(product["image"]),
                              fit: BoxFit.cover,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${item['name'] ?? 'Item'} x$quantity',
                        style: const TextStyle(fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text('\$${(price * quantity).toStringAsFixed(0)}'),
                  ],
                ),
              );
            },
          ),
          Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total', style: TextStyle(fontWeight: FontWeight.w700)),
              Text(
                '\$${_total.toStringAsFixed(2)}',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          // Cancel order option — only shown while the order is still
          // in a cancellable state (not delivered / not already cancelled).
          if (_isCancellable) ...[
            SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _openCancelDialog(context),
                icon: Icon(Icons.cancel_outlined,
                    size: 18, color: AppColors.danger),
                label: Text(
                  'Cancel Order',
                  style: TextStyle(
                      color: AppColors.danger, fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppColors.danger.withOpacity(0.4)),
                  padding: EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Modal form shown when the customer taps "Cancel Order".
/// Collects a reason (+ optional details), writes a record to the
/// `CancelledOrders` collection, and marks the original order as
/// cancelled.
class _CancelOrderDialog extends StatefulWidget {
  final String orderId;
  final Map<String, dynamic> orderData;

  const _CancelOrderDialog({
    required this.orderId,
    required this.orderData,
  });

  @override
  State<_CancelOrderDialog> createState() => _CancelOrderDialogState();
}

class _CancelOrderDialogState extends State<_CancelOrderDialog> {
  static const List<String> _reasons = [
    'Ordered by mistake',
    'Found a better price elsewhere',
    'Delivery is taking too long',
    'Changed my mind',
    'Item no longer needed',
    'Other',
  ];

  String? _selectedReason;
  final TextEditingController _detailsController = TextEditingController();
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedReason == null) {
      setState(() => _errorText = 'Please select a reason to continue.');
      return;
    }

    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser == null) return;

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();

      // 1. Log the cancellation in its own collection.
      final cancelRef = firestore.collection('CancelledOrders').doc();
      batch.set(cancelRef, {
        'orderId': widget.orderId,
        'userId': authUser.uid,
        'reason': _selectedReason,
        'details': _detailsController.text.trim(),
        'orderTotal': (widget.orderData['total'] ?? 0),
        'items': widget.orderData['items'] ?? [],
        'previousStatus':
            (widget.orderData['status'] as String?)?.toLowerCase() ??
                'processing',
        'cancelledAt': FieldValue.serverTimestamp(),
      });

      // 2. Mark the original order as cancelled.
      final orderRef = firestore.collection('orders').doc(widget.orderId);
      batch.update(orderRef, {
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your order has been cancelled.')),
        );
      }
    } catch (e) {
      setState(() {
        _isSubmitting = false;
        _errorText = 'Something went wrong. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text('Cancel this order?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Order #${widget.orderId}',
              style: TextStyle(color: AppColors.slate, fontSize: 12),
            ),
            SizedBox(height: 16),
            Text(
              'Why do you want to cancel?',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedReason,
              isExpanded: true,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                hintText: 'Select a reason',
              ),
              items: _reasons
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _selectedReason = value;
                  _errorText = null;
                });
              },
            ),
            SizedBox(height: 16),
            Text(
              'Additional details (optional)',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            SizedBox(height: 8),
            TextField(
              controller: _detailsController,
              maxLines: 3,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: EdgeInsets.all(12),
                hintText: 'Tell us a bit more...',
              ),
            ),
            if (_errorText != null) ...[
              SizedBox(height: 10),
              Text(
                _errorText!,
                style: TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: Text('Keep Order'),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.danger,
          ),
          child: _isSubmitting
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text('Confirm Cancellation'),
        ),
      ],
    );
  }
}