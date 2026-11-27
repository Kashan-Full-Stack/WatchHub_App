import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:watchhub/models/watch.dart';
import 'package:watchhub/screens/Users/Product_Detail/product_detail_screen.dart';
import 'package:watchhub/login_screen.dart';

// ---------------------------------------------------------------------------
// THEME TOKENS — same palette as HomeScreen so this screen matches the app.
// ---------------------------------------------------------------------------
class _AppColors {
  static const bg = Color(0xFFF6F6F8);
  static const ink = Color(0xFF111111);
  static const inkSoft = Color(0xFF4A4A4A);
  static const gold = Color(0xFFC9962B);
  static const goldDeep = Color(0xFF9C7412);
  static const card = Colors.white;
  static const border = Color(0xFFECECEE);
}

// Change this single number if the discount percentage ever changes.
const double kOfferDiscountPercent = 20;

class OfferScreen extends StatefulWidget {
  const OfferScreen({super.key});

  @override
  State<OfferScreen> createState() => _OfferScreenState();
}

class _OfferScreenState extends State<OfferScreen> {
  Stream<QuerySnapshot>? _allProductsStreamCache;
  Stream<QuerySnapshot> get _allProductsStream {
    return _allProductsStreamCache ??=
        FirebaseFirestore.instance.collection("Product").snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.bg,
      appBar: AppBar(
        backgroundColor: _AppColors.bg,
        elevation: 0,
        foregroundColor: _AppColors.ink,
        title: const Text(
          "Special Offer",
          style: TextStyle(fontWeight: FontWeight.w800, color: _AppColors.ink),
        ),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1E1E1E), Color(0xFF060606)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.22),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [_AppColors.gold, _AppColors.goldDeep],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.percent_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text(
                          "${20}% off on every watch — all products, all brands.",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: StreamBuilder<QuerySnapshot>(
                stream: _allProductsStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(
                        child: CircularProgressIndicator(color: _AppColors.gold),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return const _EmptyState(
                      icon: Icons.error_outline,
                      message: "Something went wrong",
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const _EmptyState(
                      icon: Icons.watch_outlined,
                      message: "No products found",
                    );
                  }

                  final products = snapshot.data!.docs;

                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: products.map((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final productId = doc.id;
                        return _OfferProductCard(
                          key: ValueKey('offer_$productId'),
                          productId: productId,
                          data: data,
                          width: (MediaQuery.of(context).size.width - 56) / 2,
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// EMPTY STATE
// ---------------------------------------------------------------------------
class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 46),
      child: Center(
        child: Column(
          children: [
            Icon(icon, size: 38, color: Colors.grey.shade400),
            const SizedBox(height: 10),
            Text(
              message,
              style: TextStyle(color: Colors.grey.shade500, fontSize: 13.5),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// OFFER PRODUCT CARD — shows original price struck through + 20% off price,
// plus a live wishlist heart icon (same Firestore doc pattern used on the
// HomeScreen: wishlist/{userId}_{productId}).
// ---------------------------------------------------------------------------
class _OfferProductCard extends StatefulWidget {
  final String productId;
  final Map<String, dynamic> data;
  final double width;

  const _OfferProductCard({
    super.key,
    required this.productId,
    required this.data,
    required this.width,
  });

  @override
  State<_OfferProductCard> createState() => _OfferProductCardState();
}

class _OfferProductCardState extends State<_OfferProductCard> {
  Stream<DocumentSnapshot>? _wishlistStreamCache;
  String? _userId;
  String? _email;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    _userId = user?.uid;
    _email = user?.email;
  }

  Stream<DocumentSnapshot> get _wishlistStream {
    return _wishlistStreamCache ??= FirebaseFirestore.instance
        .collection("wishlist")
        .doc("${_userId}_${widget.productId}")
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final productId = widget.productId;
    final width = widget.width;

    final stock = (data['stock'] as num?) ?? 0;
    final originalPrice = ((data['price'] as num?) ?? 0).toDouble();
    final discountedPrice =
        originalPrice - (originalPrice * kOfferDiscountPercent / 100);
    final image = data['image'] ?? '';
    final brand = data['brand'] ?? '';
    final name = data['name'] ?? '';
    final rating =
        (data['rating'] as num?)?.toStringAsFixed(1) ?? "4.5";

    return StreamBuilder<DocumentSnapshot>(
      stream: _wishlistStream,
      builder: (context, wishSnapshot) {
        final isFavorite = wishSnapshot.hasData && wishSnapshot.data!.exists;

        return SizedBox(
      width: width,
      child: GestureDetector(
        onTap: () {
          // Pass the discounted price through so the detail screen (and
          // cart, if added from there) reflects the offer price instead
          // of the original catalog price.
          final watch = Watch(
            id: productId,
            name: data['name'] ?? '',
            brand: data['brand'] ?? '',
            type: data['type'] ?? '',
            price: discountedPrice,
            imageUrl: data['image'] ?? '',
            gallery: data['gallery'] != null
                ? List<String>.from(data['gallery'])
                : [],
            description: data['description'] ?? '',
            specifications: data['specifications'] != null
                ? Map<String, String>.from(data['specifications'])
                : {},
            stock: data['stock'] ?? 0,
            rating: (data['rating'] as num?)?.toDouble() ?? 4.5,
            reviewCount: data['reviewCount'] ?? 0,
            isFeatured: data['isFeatured'] ?? false,
          );

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProductDetailScreen(watch: watch),
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: _AppColors.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _AppColors.border, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1.05,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                      child: Container(
                        color: const Color(0xFFF2F2F4),
                        child: image.toString().startsWith("http")
                            ? Image.network(
                                image,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.watch_outlined,
                                  color: Colors.grey,
                                  size: 40,
                                ),
                              )
                            : (image.toString().isNotEmpty
                                ? Image.memory(
                                    base64Decode(image),
                                    fit: BoxFit.cover,
                                  )
                                : const Icon(
                                    Icons.watch_outlined,
                                    color: Colors.grey,
                                    size: 40,
                                  )),
                      ),
                    ),
                    // "20% OFF" badge — top-left on every card
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          "${kOfferDiscountPercent.toInt()}% OFF",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ),
                    if (stock <= 0)
                      Positioned(
                        top: 38,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.75),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: const Text(
                            "OUT OF STOCK",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ),
                    // Wishlist heart icon — top-right, same behaviour as
                    // the HomeScreen cards: guests get sent to login,
                    // logged-in users toggle the wishlist doc directly.
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () async {
                          if (_userId == null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LoginScreen(),
                              ),
                            );
                            return;
                          }

                          final wishlistRef = FirebaseFirestore.instance
                              .collection("wishlist")
                              .doc("${_userId}_$productId");

                          if (isFavorite) {
                            await wishlistRef.delete();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  content: Text("Removed from wishlist"),
                                ),
                              );
                            }
                          } else {
                            await wishlistRef.set({
                              "userId": _userId,
                              "email": _email,
                              "productId": productId,
                              "image": data['image'] ?? '',
                              "brand": data['brand'] ?? '',
                              "name": data['name'] ?? '',
                              // Store the discounted price so the
                              // wishlist screen shows the offer price too.
                              "price": discountedPrice,
                              "addedAt": FieldValue.serverTimestamp(),
                            });
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  behavior: SnackBarBehavior.floating,
                                  content: Text("Added to wishlist"),
                                ),
                              );
                            }
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.92),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.10),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            isFavorite
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: isFavorite
                                ? Colors.redAccent
                                : _AppColors.ink,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            brand.toString().toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _AppColors.goldDeep,
                              fontWeight: FontWeight.w800,
                              fontSize: 11.5,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: _AppColors.gold,
                              size: 15,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              rating,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _AppColors.inkSoft,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _AppColors.ink,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Original price (struck through) + discounted price
                    Row(
                      children: [
                        Text(
                          "\$${originalPrice.toStringAsFixed(0)}",
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            "\$${discountedPrice.toStringAsFixed(0)}",
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _AppColors.ink,
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Save \$${(originalPrice - discountedPrice).toStringAsFixed(0)}",
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: _AppColors.ink,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
      },
    );
  }
}