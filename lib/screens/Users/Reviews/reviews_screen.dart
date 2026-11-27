import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../models/watch.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/rating_stars.dart';

enum ReviewSort { newest, mostHelpful }

class ReviewsScreen extends StatefulWidget {
  final Watch watch;

  const ReviewsScreen({required this.watch, super.key});

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  final CollectionReference _reviews =
      FirebaseFirestore.instance.collection('reviews');

  ReviewSort _sort = ReviewSort.newest;
  int _newRating = 5;
  bool _submitting = false;
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    final comment = _commentController.text.trim();
    if (comment.isEmpty) return;

    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login first')),
      );
      return;
    }

    setState(() => _submitting = true);

    try {
      // userName kept simple (email prefix) to match the pattern already
      // used elsewhere in the app (e.g. HomeScreen's header greeting).
      final userName = authUser.displayName?.isNotEmpty == true
          ? authUser.displayName!
          : (authUser.email?.split('@').first ?? 'Guest');

      await _reviews.add({
        'productId': widget.watch.id,
        'userId': authUser.uid,
        'userName': userName,
        'rating': _newRating,
        'comment': comment,
        'helpfulCount': 0,
        // Reviews start hidden — they only appear here once an admin
        // flips this to 'approved' (e.g. from an admin reviews screen).
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      _commentController.clear();
      setState(() => _newRating = 5);
      FocusScope.of(context).unfocus();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Thanks! Your review was submitted and is awaiting approval.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit review: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _markHelpful(String reviewId) async {
    try {
      await _reviews.doc(reviewId).update({
        'helpfulCount': FieldValue.increment(1),
      });
    } catch (_) {
      // Non-critical — silently ignore if it fails.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reviews')),
      body: StreamBuilder<QuerySnapshot>(
        // Only approved reviews are shown here. No orderBy on purpose —
        // combining where(status) + where(productId) + orderBy would need
        // a composite index; sorting is done client-side below instead.
        stream: _reviews
            .where('productId', isEqualTo: widget.watch.id)
            .where('status', isEqualTo: 'approved')
            .snapshots(),
        builder: (context, snapshot) {
          var docs = snapshot.data?.docs ?? [];

          docs = List.from(docs)
            ..sort((a, b) {
              final aData = a.data() as Map<String, dynamic>;
              final bData = b.data() as Map<String, dynamic>;

              if (_sort == ReviewSort.mostHelpful) {
                final aHelpful = (aData['helpfulCount'] ?? 0) as num;
                final bHelpful = (bData['helpfulCount'] ?? 0) as num;
                return bHelpful.compareTo(aHelpful);
              }

              final aTime = aData['createdAt'];
              final bTime = bData['createdAt'];
              if (aTime is! Timestamp || bTime is! Timestamp) return 0;
              return bTime.compareTo(aTime);
            });

          final avgRating = docs.isEmpty
              ? 0.0
              : docs.fold<double>(
                    0,
                    (sum, doc) =>
                        sum + ((doc.data() as Map<String, dynamic>)['rating'] ?? 0).toDouble(),
                  ) /
                  docs.length;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.star_rounded, color: AppColors.gold, size: 22),
                        const SizedBox(width: 4),
                        Text(
                          docs.isEmpty
                              ? 'No ratings yet'
                              : '${avgRating.toStringAsFixed(1)} · ${docs.length} review${docs.length == 1 ? '' : 's'}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    DropdownButton<ReviewSort>(
                      value: _sort,
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(
                          value: ReviewSort.newest,
                          child: Text('Newest'),
                        ),
                        DropdownMenuItem(
                          value: ReviewSort.mostHelpful,
                          child: Text('Most helpful'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _sort = value);
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: snapshot.connectionState == ConnectionState.waiting
                    ? const Center(child: CircularProgressIndicator())
                    : docs.isEmpty
                        ? EmptyState(
                            icon: Icons.rate_review_outlined,
                            title: 'No reviews yet',
                            message: 'Be the first to share your experience.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                            itemCount: docs.length,
                            separatorBuilder: (_, __) => const Divider(height: 28),
                            itemBuilder: (context, index) => _ReviewTile(
                              reviewId: docs[index].id,
                              data: docs[index].data() as Map<String, dynamic>,
                              onMarkHelpful: _markHelpful,
                            ),
                          ),
              ),
              _buildComposer(context),
            ],
          );
        },
      ),
    );
  }

  Widget _buildComposer(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, -3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Write a review', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          RatingStars(
            rating: _newRating.toDouble(),
            size: 26,
            onRate: (value) => setState(() => _newRating = value),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _commentController,
            maxLines: 2,
            decoration: const InputDecoration(hintText: 'Share your thoughts...'),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _submitting ? null : _submitReview,
              child: _submitting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)),
                    )
                  : const Text('Submit review'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final String reviewId;
  final Map<String, dynamic> data;
  final ValueChanged<String> onMarkHelpful;

  const _ReviewTile({
    required this.reviewId,
    required this.data,
    required this.onMarkHelpful,
  });

  @override
  Widget build(BuildContext context) {
    final userName = (data['userName'] as String?) ?? 'Guest';
    final rating = (data['rating'] ?? 0).toDouble();
    final comment = (data['comment'] as String?) ?? '';
    final helpfulCount = (data['helpfulCount'] ?? 0) as num;
    final createdAt = data['createdAt'];
    final date = createdAt is Timestamp ? createdAt.toDate() : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(userName, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(
              date != null ? '${date.day}/${date.month}/${date.year}' : '',
              style: TextStyle(color: AppColors.slate, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 4),
        RatingStars(rating: rating, size: 15),
        const SizedBox(height: 8),
        Text(comment, style: TextStyle(color: AppColors.slate, height: 1.4)),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => onMarkHelpful(reviewId),
          child: Row(
            children: [
              Icon(Icons.thumb_up_alt_outlined, size: 15, color: AppColors.slate),
              const SizedBox(width: 6),
              Text(
                'Helpful ($helpfulCount)',
                style: TextStyle(color: AppColors.slate, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }
}