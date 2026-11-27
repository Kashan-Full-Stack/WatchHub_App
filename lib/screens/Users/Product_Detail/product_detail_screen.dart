import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/watch.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/wishlist_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/rating_stars.dart';
import '../../../login_screen.dart';
import '../Reviews/reviews_screen.dart';
import 'dart:convert';

class ProductDetailScreen extends StatefulWidget {
  final Watch watch;

  const ProductDetailScreen({required this.watch, super.key});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final CollectionReference products =
      FirebaseFirestore.instance.collection("cart");
  final cartRef = FirebaseFirestore.instance.collection("cart");
  final CollectionReference _reviews =
      FirebaseFirestore.instance.collection("reviews");

  final user = FirebaseAuth.instance.currentUser;

  // Guest guard: shared by the "Add to cart" button and the wishlist
  // heart icon. If nobody is logged in, send them to LoginScreen instead
  // of touching cart/wishlist state. Returns true if it's safe to proceed.
  bool _requireLogin() {
    if (FirebaseAuth.instance.currentUser == null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return false;
    }
    return true;
  }

  Future<void> addToCartFirebase({
    required String productId,
    required int quantity,
  }) async {
    final watch = widget.watch;
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      print("User not logged in");
      return;
    }

    final docId = "${user.uid}_$productId";
    final docRef = cartRef.doc(docId);
    final doc = await docRef.get();

    if (doc.exists) {
      await docRef.update({
        "quantity": FieldValue.increment(quantity),
      });
    } else {
      await docRef.set({
        "userId": user.uid,
        "productId": watch.id,
        "name": watch.name,
        "brand": watch.brand,
        "price": watch.price,
        "imageUrl": watch.imageUrl,
        "quantity": quantity,
        "createdAt": FieldValue.serverTimestamp(),
      });
    }
  }

  int _galleryIndex = 0;
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final watch = widget.watch;
    final cart = context.watch<CartProvider>();
    final wishlist = context.watch<WishlistProvider>();
    final isWished = wishlist.contains(watch.id);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: Colors.white,
                expandedHeight: 360,
                leading: _circleIconButton(
                  Icons.arrow_back,
                  () => Navigator.pop(context),
                ),
                actions: [
                  _circleIconButton(
                    isWished ? Icons.favorite : Icons.favorite_border,
                    () {
                      // Guest -> LoginScreen. Logged-in -> toggle as before.
                      if (!_requireLogin()) return;
                      wishlist.toggle(watch);
                    },
                    color: isWished ? AppColors.danger : AppColors.ink,
                  ),
                  SizedBox(width: 8),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Column(
                    children: [
                      Expanded(
                        child: Builder(
                          builder: (_) {
                            final image = watch.gallery.isNotEmpty
                                ? watch.gallery[_galleryIndex]
                                : watch.imageUrl;

                            return GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        _ZoomableImageScreen(image: image),
                                    fullscreenDialog: true,
                                  ),
                                );
                              },
                              child: Builder(
                                builder: (_) {
                                  try {
                                    if (image.startsWith('http')) {
                                      return Image.network(
                                        image,
                                        fit: BoxFit.cover,
                                        width: double.infinity,
                                      );
                                    }

                                    return Image.memory(
                                      base64Decode(image),
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                    );
                                  } catch (_) {
                                    return Container(
                                      color: AppColors.charcoalLight,
                                      child: const Center(
                                        child: Icon(
                                          Icons.watch,
                                          size: 60,
                                          color: Colors.amber,
                                        ),
                                      ),
                                    );
                                  }
                                },
                              ),
                            );
                          },
                        ),
                      ),
                      if (watch.gallery.length > 1)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(watch.gallery.length, (i) {
                              return GestureDetector(
                                onTap: () => setState(() => _galleryIndex = i),
                                child: Container(
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 3),
                                  height: 6,
                                  width: _galleryIndex == i ? 20 : 6,
                                  decoration: BoxDecoration(
                                    color: _galleryIndex == i
                                        ? AppColors.gold
                                        : AppColors.slate.withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 130),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        watch.brand.toUpperCase(),
                        style: TextStyle(
                          color: AppColors.gold,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        watch.name,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Live rating + review count, computed from
                      // approved reviews in Firestore — replaces the
                      // old static watch.rating / watch.reviewCount.
                      StreamBuilder<QuerySnapshot>(
                        stream: _reviews
                            .where('productId', isEqualTo: watch.id)
                            .where('status', isEqualTo: 'approved')
                            .snapshots(),
                        builder: (context, snapshot) {
                          final docs = snapshot.data?.docs ?? [];

                          final avgRating = docs.isEmpty
                              ? 0.0
                              : docs.fold<double>(
                                    0,
                                    (sum, doc) =>
                                        sum +
                                        ((doc.data() as Map<String, dynamic>)['rating'] ?? 0)
                                            .toDouble(),
                                  ) /
                                  docs.length;

                          return Row(
                            children: [
                              RatingStars(rating: avgRating),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ReviewsScreen(watch: watch),
                                  ),
                                ),
                                child: Text(
                                  docs.isEmpty
                                      ? 'No reviews yet'
                                      : '${avgRating.toStringAsFixed(1)} (${docs.length} review${docs.length == 1 ? '' : 's'})',
                                  style: TextStyle(
                                    color: AppColors.slate,
                                    fontSize: 13,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),

                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Text(
                            '\$${watch.price.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: watch.inStock
                                  ? AppColors.success.withOpacity(0.12)
                                  : AppColors.danger.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              watch.inStock
                                  ? 'In stock (${watch.stock})'
                                  : 'Out of stock',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: watch.inStock
                                    ? AppColors.success
                                    : AppColors.danger,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      const Text('Description',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 8),
                      Text(
                        watch.description,
                        style: TextStyle(color: AppColors.slate, height: 1.5),
                      ),
                      const SizedBox(height: 22),
                      const Text('Specifications',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 10),
                      ...watch.specifications.entries.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(entry.key,
                                  style: TextStyle(color: AppColors.slate)),
                              Text(
                                entry.value,
                                style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.ink),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),

                      // "View all reviews" button now shows a live
                      // approved-review count too.
                      StreamBuilder<QuerySnapshot>(
                        stream: _reviews
                            .where('productId', isEqualTo: watch.id)
                            .where('status', isEqualTo: 'approved')
                            .snapshots(),
                        builder: (context, snapshot) {
                          final count = snapshot.data?.docs.length ?? 0;
                          return OutlinedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ReviewsScreen(watch: watch),
                              ),
                            ),
                            icon: const Icon(Icons.rate_review_outlined),
                            label: Text('View all $count reviews'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(
                                  color: AppColors.slate.withOpacity(0.3)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      border:
                          Border.all(color: AppColors.slate.withOpacity(0.3)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: _quantity > 1
                              ? () => setState(() => _quantity--)
                              : null,
                          icon: const Icon(Icons.remove, size: 18),
                        ),
                        Text('$_quantity',
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        IconButton(
                          onPressed: _quantity < watch.stock
                              ? () => setState(() => _quantity++)
                              : null,
                          icon: const Icon(Icons.add, size: 18),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: watch.inStock
                          ? () async {
                              // Guest -> LoginScreen instead of adding to
                              // cart. Logged-in -> proceed as before.
                              if (!_requireLogin()) return;

                              // Guard against adding more than what's in
                              // stock, accounting for quantity already
                              // in the cart from a previous "Add to cart".
                              final existingQty = cart.items
                                  .where((item) => item.watch.id == watch.id)
                                  .fold<int>(0, (sum, item) => sum + item.quantity);

                              if (existingQty + _quantity > watch.stock) {
                                final remaining = watch.stock - existingQty;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      remaining > 0
                                          ? 'Only $remaining more available (stock: ${watch.stock})'
                                          : 'You already have the maximum stock (${watch.stock}) in your cart',
                                    ),
                                    backgroundColor: AppColors.danger,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                                return;
                              }

                              cart.add(watch, quantity: _quantity);

                              await addToCartFirebase(
                                productId: watch.id,
                                quantity: _quantity,
                              );

                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('${watch.name} added to cart'),
                                  backgroundColor: AppColors.ink,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          : null,
                      child: Text(
                        cart.contains(watch.id)
                            ? 'Add more to cart'
                            : 'Add to cart',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleIconButton(IconData icon, VoidCallback onTap, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8),
            ],
          ),
          child: Icon(icon, size: 20, color: color ?? AppColors.ink),
        ),
      ),
    );
  }
}

// ============================================================================
// ============================ ZOOMABLE IMAGE VIEWER =======================
// ============================================================================
class _ZoomableImageScreen extends StatefulWidget {
  final String image;

  const _ZoomableImageScreen({required this.image});

  @override
  State<_ZoomableImageScreen> createState() => _ZoomableImageScreenState();
}

class _ZoomableImageScreenState extends State<_ZoomableImageScreen>
    with SingleTickerProviderStateMixin {
  final TransformationController _transformationController =
      TransformationController();
  TapDownDetails? _doubleTapDetails;
  late final AnimationController _animController;
  Animation<Matrix4>? _animation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() {
        _transformationController.value = _animation!.value;
      });
  }

  @override
  void dispose() {
    _animController.dispose();
    _transformationController.dispose();
    super.dispose();
  }

  void _handleDoubleTap() {
    Matrix4 endMatrix;

    if (_transformationController.value != Matrix4.identity()) {
      endMatrix = Matrix4.identity();
    } else {
      final position = _doubleTapDetails!.localPosition;
      endMatrix = Matrix4.identity()
        ..translate(-position.dx * 2, -position.dy * 2)
        ..scale(3.0);
    }

    _animation = Matrix4Tween(
      begin: _transformationController.value,
      end: endMatrix,
    ).animate(
      CurveTween(curve: Curves.easeOut).animate(_animController),
    );
    _animController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final image = widget.image;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: GestureDetector(
        onDoubleTapDown: (details) => _doubleTapDetails = details,
        onDoubleTap: _handleDoubleTap,
        child: Center(
          child: InteractiveViewer(
            transformationController: _transformationController,
            minScale: 1.0,
            maxScale: 5.0,
            child: Builder(
              builder: (_) {
                try {
                  if (image.startsWith('http')) {
                    return Image.network(
                      image,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      errorBuilder: (context, error, stack) => const Icon(
                        Icons.watch,
                        size: 80,
                        color: Colors.white54,
                      ),
                    );
                  }

                  return Image.memory(
                    base64Decode(image),
                    fit: BoxFit.contain,
                    width: double.infinity,
                  );
                } catch (_) {
                  return const Icon(
                    Icons.watch,
                    size: 80,
                    color: Colors.white54,
                  );
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}