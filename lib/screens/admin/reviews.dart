import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Colors matched to the existing admin screens' peach/cream card style.
class _AdminColors {
  static const background = Color(0xFFF6F1EA);
  static const card = Color(0xFFFBEEDC);
  static const ink = Color(0xFF3A3A3A);
  static const slate = Color(0xFF7A7A7A);
  static const gold = Color(0xFFE0A93D);
  static const success = Color(0xFF3FAE6B);
  static const danger = Color(0xFFE0503D);
}

enum _ReviewFilter { pending, approved, all }

class AdminReviewsScreen extends StatefulWidget {
  const AdminReviewsScreen({super.key});

  @override
  State<AdminReviewsScreen> createState() => _AdminReviewsScreenState();
}

class _AdminReviewsScreenState extends State<AdminReviewsScreen> {
  final CollectionReference _reviews =
      FirebaseFirestore.instance.collection('reviews');

  _ReviewFilter _filter = _ReviewFilter.pending;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AdminColors.background,
      appBar: AppBar(
        backgroundColor: _AdminColors.background,
        elevation: 0,
        foregroundColor: _AdminColors.ink,
        title: const Text('Reviews', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(
              children: [
                _filterChip('Pending', _ReviewFilter.pending),
                const SizedBox(width: 8),
                _filterChip('Approved', _ReviewFilter.approved),
                const SizedBox(width: 8),
                _filterChip('All', _ReviewFilter.all),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // No orderBy on purpose — avoids needing a composite index
              // when combined with the status filter. Sorted client-side.
              stream: _reviews.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Could not load reviews.\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _AdminColors.slate),
                      ),
                    ),
                  );
                }

                var docs = snapshot.data?.docs ?? [];

                if (_filter != _ReviewFilter.all) {
                  final wanted = _filter == _ReviewFilter.pending ? 'pending' : 'approved';
                  docs = docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return (data['status'] as String?) == wanted;
                  }).toList();
                }

                docs = List.from(docs)
                  ..sort((a, b) {
                    final aTime = (a.data() as Map<String, dynamic>)['createdAt'];
                    final bTime = (b.data() as Map<String, dynamic>)['createdAt'];
                    if (aTime is! Timestamp || bTime is! Timestamp) return 0;
                    return bTime.compareTo(aTime);
                  });

                if (docs.isEmpty) {
                  return Center(
                    child: Text(
                      _filter == _ReviewFilter.pending
                          ? 'No reviews waiting for approval.'
                          : 'No reviews found.',
                      style: const TextStyle(color: _AdminColors.slate),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  itemCount: docs.length,
                  itemBuilder: (context, index) => _ReviewAdminCard(
                    reviewId: docs[index].id,
                    data: docs[index].data() as Map<String, dynamic>,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, _ReviewFilter value) {
    final selected = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _AdminColors.ink : Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : _AdminColors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _ReviewAdminCard extends StatelessWidget {
  final String reviewId;
  final Map<String, dynamic> data;

  const _ReviewAdminCard({required this.reviewId, required this.data});

  String get _status => (data['status'] as String?) ?? 'pending';

  Color get _statusColor {
    switch (_status) {
      case 'approved':
        return _AdminColors.success;
      case 'rejected':
        return _AdminColors.danger;
      default:
        return _AdminColors.gold;
    }
  }

  Future<void> _updateStatus(BuildContext context, String newStatus) async {
    try {
      await FirebaseFirestore.instance
          .collection('reviews')
          .doc(reviewId)
          .update({'status': newStatus});

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Review $newStatus')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update review: $e')),
      );
    }
  }

  Future<void> _deleteReview(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete review?'),
        content: const Text('This will permanently delete this review.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete', style: TextStyle(color: _AdminColors.danger)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await FirebaseFirestore.instance.collection('reviews').doc(reviewId).delete();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete review: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userName = (data['userName'] as String?) ?? 'Guest';
    final comment = (data['comment'] as String?) ?? '';
    final rating = (data['rating'] ?? 0).toDouble();
    final productId = (data['productId'] as String?) ?? '';
    final createdAt = data['createdAt'];
    final date = createdAt is Timestamp ? createdAt.toDate() : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _AdminColors.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  userName,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: _AdminColors.ink),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _statusColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _status[0].toUpperCase() + _status.substring(1),
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: List.generate(5, (i) {
              return Icon(
                i < rating.round() ? Icons.star_rounded : Icons.star_border_rounded,
                size: 16,
                color: _AdminColors.gold,
              );
            }),
          ),
          const SizedBox(height: 6),
          Text(comment, style: const TextStyle(color: _AdminColors.ink, fontSize: 13)),
          const SizedBox(height: 6),
          Text(
            'Product ID: $productId${date != null ? ' · ${date.day}/${date.month}/${date.year}' : ''}',
            style: const TextStyle(color: _AdminColors.slate, fontSize: 11),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (_status != 'approved')
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _updateStatus(context, 'approved'),
                    icon: const Icon(Icons.check, size: 16, color: _AdminColors.success),
                    label: const Text('Approve', style: TextStyle(color: _AdminColors.success)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: _AdminColors.success),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              if (_status != 'approved') const SizedBox(width: 10),
              if (_status != 'rejected')
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _updateStatus(context, 'rejected'),
                    icon: const Icon(Icons.close, size: 16, color: _AdminColors.danger),
                    label: const Text('Reject', style: TextStyle(color: _AdminColors.danger)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: _AdminColors.danger),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              const SizedBox(width: 10),
              IconButton(
                onPressed: () => _deleteReview(context),
                icon: const Icon(Icons.delete_outline, color: _AdminColors.slate),
              ),
            ],
          ),
        ],
      ),
    );
  }
}