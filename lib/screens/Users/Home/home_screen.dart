import 'dart:convert';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:watchhub/models/watch.dart';
import 'package:watchhub/screens/Users/Analog%20&%20Digital/categoryproduct.dart';
import 'package:watchhub/screens/Users/Cart/cart_screen.dart';
import 'package:watchhub/screens/Users/Offer/Offer.dart';
import 'package:watchhub/screens/Users/Product_Detail/product_detail_screen.dart';
import 'package:watchhub/screens/Users/Wishlist/wishlist_screen.dart';
import 'package:watchhub/login_screen.dart';
import '../../../widgets/section_title.dart';
import '../Search/search_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ---------------------------------------------------------------------------
// THEME TOKENS — tweak these and the whole screen updates consistently.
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

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;

  Stream<QuerySnapshot>? _wishlistCountStreamCache;
  Stream<QuerySnapshot> get _wishlistCountStream {
    return _wishlistCountStreamCache ??= FirebaseFirestore.instance
        .collection("wishlist")
        .where("userId", isEqualTo: _uid)
        .snapshots();
  }

  Stream<QuerySnapshot>? _cartCountStreamCache;
  Stream<QuerySnapshot> get _cartCountStream {
    return _cartCountStreamCache ??= FirebaseFirestore.instance
        .collection("cart")
        .where("userId", isEqualTo: _uid)
        .snapshots();
  }

  String _selectedBrand = "All Brands";
  // ignore: prefer_final_fields
  String _selectedCategory = "All Categories";
  // ignore: prefer_final_fields
  String _selectedStock = "Stock";

  RangeValues? _priceRange;

  Stream<QuerySnapshot>? _featuredStreamCache;
  Stream<QuerySnapshot> get _featuredStream {
    return _featuredStreamCache ??= FirebaseFirestore.instance
        .collection("Product")
        .orderBy("createdAt", descending: true)
        .limit(5)
        .snapshots();
  }

  Stream<QuerySnapshot>? _allProductsStreamCache;
  Stream<QuerySnapshot> get _allProductsStream {
    return _allProductsStreamCache ??=
        FirebaseFirestore.instance.collection("Product").snapshots();
  }

  List<QueryDocumentSnapshot> _applyFilters(List<QueryDocumentSnapshot> docs) {
    var filtered = docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final brand = (data['brand'] ?? '').toString();
      final category = (data['category'] ?? '').toString();
      final stock = (data['stock'] as num?) ?? 0;
      final price = ((data['price'] as num?) ?? 0).toDouble();

      final matchesBrand =
          _selectedBrand == 'All Brands' || brand == _selectedBrand;
      final matchesCategory = _selectedCategory == 'All Categories' ||
          category == _selectedCategory;
      final matchesStock = _selectedStock == 'Stock' ||
          (_selectedStock == 'In Stock' && stock > 0) ||
          (_selectedStock == 'Out of Stock' && stock <= 0);
      final matchesPrice = _priceRange == null ||
          (price >= _priceRange!.start && price <= _priceRange!.end);

      return matchesBrand && matchesCategory && matchesStock && matchesPrice;
    }).toList();

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.bg,
      body: SafeArea(
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _buildHeader(context)),
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.only(top: 16, bottom: 10),
                    child: _BannerCarousel(),
                  ),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: 16),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: [
                        Expanded(
                          child: _CategoryTile(
                            imageUrl:
                                "https://images.unsplash.com/photo-1547996160-81dfa63595aa?w=1200",
                            label: "Analog\nWatches",
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const CategoryProductsScreen(
                                    category: 'Analog'),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _CategoryTile(
                            imageUrl:
                                "https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=1200",
                            label: "Digital\nWatches",
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const CategoryProductsScreen(
                                    category: 'Digital'),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                    child: SectionTitle(
                      title: 'Featured Pieces',
                      actionLabel: 'See all',
                      onAction: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const SearchScreen()),
                        );
                      },
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _featuredStream,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Padding(
                          padding: EdgeInsets.all(30),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: _AppColors.gold,
                            ),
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

                      // Responsive: card width scales with screen width
                      // (clamped so it never gets absurdly small/huge), and
                      // the list height is derived FROM that width instead
                      // of being a fixed magic number — so it can never be
                      // too short (overflow) or wastefully tall on any
                      // device, phone or tablet.
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          final cardWidth =
                              (constraints.maxWidth * 0.46).clamp(160.0, 220.0);
                          final imageHeight = cardWidth / 1.05;
                          const textBlockHeight = 120.0;
                          final listHeight = imageHeight + textBlockHeight;

                          return SizedBox(
                            height: listHeight,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              primary: false,
                              physics: const BouncingScrollPhysics(),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              itemCount: products.length,
                              itemBuilder: (context, index) {
                                final doc = products[index];
                                final data = doc.data() as Map<String, dynamic>;
                                final productId = doc.id;

                                return Padding(
                                  padding: const EdgeInsets.only(right: 16),
                                  child: _ProductCardWithWishlist(
                                    key: ValueKey('featured_$productId'),
                                    productId: productId,
                                    data: data,
                                    width: cardWidth,
                                    featured: true,
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 6),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final cardWidth = (constraints.maxWidth - 24) / 3;

                        return Row(
                          children: [
                            SizedBox(
                              width: cardWidth,
                              child: _featureCard(
                                Icons.verified_user_outlined,
                                "100% Original",
                                "Authentic watch",
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: cardWidth,
                              child: _featureCard(
                                Icons.local_shipping_outlined,
                                "Free Shipping",
                                "Free delivery",
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: cardWidth,
                              child: _featureCard(
                                Icons.refresh,
                                "Easy Returns",
                                "7 days easy",
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                    child: SectionTitle(title: 'Shop by Brands'),
                  ),
                ),
                SliverToBoxAdapter(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _allProductsStream,
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: _AppColors.gold,
                            ),
                          ),
                        );
                      }

                      final docs = snapshot.data!.docs;

                      final Set<String> brandSet = {"All Brands"};
                      double minPrice = 0;
                      double maxPrice = 0;

                      for (var doc in docs) {
                        final data = doc.data() as Map<String, dynamic>;

                        final brand = (data["brand"] ?? "").toString().trim();
                        if (brand.isNotEmpty) {
                          brandSet.add(brand);
                        }

                        final price = ((data["price"] as num?) ?? 0).toDouble();
                        if (price < minPrice) minPrice = price;
                        if (price > maxPrice) maxPrice = price;
                      }

                      if (minPrice == double.infinity) minPrice = 0;
                      if (maxPrice <= minPrice) maxPrice = minPrice + 1;

                      _priceRange ??= RangeValues(minPrice, maxPrice);
                      final currentRange = RangeValues(
                        _priceRange!.start.clamp(minPrice, maxPrice),
                        _priceRange!.end.clamp(minPrice, maxPrice),
                      );

                      return _FilterControls(
                        key: ValueKey(
                            'filters_${minPrice}_${maxPrice}_${brandSet.length}'),
                        brands: brandSet.toList(),
                        selectedBrand: _selectedBrand,
                        minPrice: minPrice,
                        maxPrice: maxPrice,
                        initialRange: currentRange,
                        onBrandSelected: (brand) {
                          setState(() {
                            _selectedBrand = brand;
                          });
                        },
                        onPriceRangeCommitted: (range) {
                          setState(() {
                            _priceRange = range;
                          });
                        },
                      );
                    },
                  ),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: 6),
                ),
                SliverToBoxAdapter(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _allProductsStream,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Padding(
                          padding: EdgeInsets.all(30),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: _AppColors.gold,
                            ),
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

                      final products = _applyFilters(snapshot.data!.docs);

                      if (products.isEmpty) {
                        return const _EmptyState(
                          icon: Icons.filter_alt_off_outlined,
                          message: "No products match these filters",
                        );
                      }

                      return Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            // Column count adapts to available width instead
                            // of being hard-locked to 2 — small phones get 2,
                            // wider phones/tablets get 3-4, so cards stay a
                            // sensible, readable size on every device.
                            const spacing = 16.0;
                            const minCardWidth = 150.0;
                            int crossAxisCount =
                                (constraints.maxWidth / minCardWidth).floor();
                            if (crossAxisCount < 2) crossAxisCount = 2;
                            if (crossAxisCount > 4) crossAxisCount = 4;

                            final cardWidth = (constraints.maxWidth -
                                    (spacing * (crossAxisCount - 1))) /
                                crossAxisCount;

                            return Wrap(
                              spacing: spacing,
                              runSpacing: spacing,
                              children: products.map((doc) {
                                final data = doc.data() as Map<String, dynamic>;
                                final productId = doc.id;
                                return _ProductCardWithWishlist(
                                  key: ValueKey('all_$productId'),
                                  productId: productId,
                                  data: data,
                                  width: cardWidth,
                                );
                              }).toList(),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
                // Extra space so content isn't hidden behind the fixed offer banner
                const SliverToBoxAdapter(
                  child: SizedBox(height: 130),
                ),
              ],
            ),
            // Offer banner - stuck right above the bottom bar
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildOfferBanner(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Wrapped in Expanded + Flexible text so a narrow screen (or a
              // longer app name) shrinks/truncates gracefully instead of
              // pushing the wishlist/cart icons off-screen (RenderFlex
              // overflow).
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [_AppColors.gold, _AppColors.goldDeep],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: _AppColors.gold.withOpacity(0.35),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.watch_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        "WatchHub",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _AppColors.ink,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _HeaderIconWithBadge(
                    icon: Icons.favorite_border,
                    countStream: _wishlistCountStream,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const WishlistScreen()),
                      );
                    },
                  ),
                  const SizedBox(width: 10),
                  _HeaderIconWithBadge(
                    icon: Icons.shopping_bag_outlined,
                    countStream: _cartCountStream,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => CartScreen()),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const SearchScreen(),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 15,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _AppColors.border, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.search,
                    color: Colors.grey.shade500,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Search brand, style, or type',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 14,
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

  Widget _buildOfferBanner() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final small = constraints.maxWidth < 370;

        return Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          padding: EdgeInsets.all(small ? 14 : 18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xff1B1B1B),
                Color(0xff050505),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: small ? 46 : 54,
                height: small ? 46 : 54,
                decoration: BoxDecoration(
                  color: _AppColors.gold,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.percent,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: small ? 10 : 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Special Offer!",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: small ? 17 : 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Up to 20% off on selected watches",
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: small ? 11 : 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              FittedBox(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const OfferScreen(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _AppColors.gold,
                    foregroundColor: Colors.black,
                    padding: EdgeInsets.symmetric(
                      horizontal: small ? 14 : 18,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "Shop Now",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward, size: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade500, fontSize: 13.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// CATEGORY TILE (Analog / Digital)
// ---------------------------------------------------------------------------
class _CategoryTile extends StatelessWidget {
  final String imageUrl;
  final String label;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.imageUrl,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Height scales with the tile's own width (set by its Expanded
          // parent) instead of a flat 100px, so it stays proportional on
          // both narrow phones and wide tablets.
          final tileHeight = (constraints.maxWidth * 0.62).clamp(84.0, 130.0);

          return Container(
            height: tileHeight,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.10),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(imageUrl, fit: BoxFit.cover),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withOpacity(0.75),
                          Colors.black.withOpacity(0.15),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    bottom: 12,
                    right: 14,
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        height: 1.15,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.22),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_outward_rounded,
                        color: Colors.white,
                        size: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// BANNER CAROUSEL
// ---------------------------------------------------------------------------
class _BannerCarousel extends StatefulWidget {
  const _BannerCarousel();

  @override
  State<_BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<_BannerCarousel> {
  int _currentBanner = 0;

  static const List<String> _bannerImages = [
    'https://images.unsplash.com/photo-1547996160-81dfa63595aa?w=800',
    'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=800',
    'https://images.unsplash.com/photo-1434056886845-dac89ffe9b56?w=800',
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Banner height and font sizes derive from the available width so
        // the carousel looks right on small phones, big phones, AND
        // tablets, instead of a single fixed 210px height.
        final bannerHeight = (constraints.maxWidth * 0.62).clamp(170.0, 260.0);
        final small = constraints.maxWidth < 360;

        return Column(
          children: [
            CarouselSlider.builder(
              itemCount: _bannerImages.length,
              options: CarouselOptions(
                height: bannerHeight,
                viewportFraction: 1.0,
                enlargeCenterPage: false,
                autoPlay: true,
                autoPlayInterval: const Duration(seconds: 3),
                autoPlayAnimationDuration: const Duration(milliseconds: 700),
                onPageChanged: (index, reason) {
                  setState(() {
                    _currentBanner = index;
                  });
                },
              ),
              itemBuilder: (context, index, realIndex) {
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.14),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(_bannerImages[index], fit: BoxFit.cover),
                        Container(
                          padding: EdgeInsets.all(small ? 14 : 20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.black.withOpacity(.78),
                                Colors.black.withOpacity(.25),
                                Colors.transparent,
                              ],
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _AppColors.gold,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  "PREMIUM COLLECTION",
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Luxury Watches",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: small ? 22 : 28,
                                  fontWeight: FontWeight.bold,
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(height: 14),
                              InkWell(
                                borderRadius: BorderRadius.circular(30),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const CategoryProductsScreen(
                                        category: 'Analog',
                                      ), // Apni screen ka naam likhein
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 22,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        "Shop Now",
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                      SizedBox(width: 6),
                                      Icon(
                                        Icons.arrow_forward,
                                        size: 14,
                                        color: Colors.black,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _bannerImages.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _currentBanner == index ? 20 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: _currentBanner == index
                        ? _AppColors.gold
                        : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// FILTER CONTROLS
// ---------------------------------------------------------------------------
class _FilterControls extends StatefulWidget {
  final List<String> brands;
  final String selectedBrand;
  final double minPrice;
  final double maxPrice;
  final RangeValues initialRange;
  final ValueChanged<String> onBrandSelected;
  final ValueChanged<RangeValues> onPriceRangeCommitted;

  const _FilterControls({
    super.key,
    required this.brands,
    required this.selectedBrand,
    required this.minPrice,
    required this.maxPrice,
    required this.initialRange,
    required this.onBrandSelected,
    required this.onPriceRangeCommitted,
  });

  @override
  State<_FilterControls> createState() => _FilterControlsState();
}

class _FilterControlsState extends State<_FilterControls> {
  late RangeValues _liveRange = widget.initialRange;

  Widget _buildBrandChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    bool showCheck = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? _AppColors.ink : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: selected ? _AppColors.ink : _AppColors.border,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.16),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected && showCheck) ...[
              const Icon(Icons.check_circle, size: 15, color: _AppColors.gold),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : _AppColors.inkSoft,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 44,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            primary: false,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: widget.brands.length,
            itemBuilder: (context, index) {
              final brand = widget.brands[index];
              final selected = widget.selectedBrand == brand;
              return _buildBrandChip(
                label: brand == "All Brands" ? "All" : brand,
                selected: selected,
                showCheck: brand == "All Brands",
                onTap: () => widget.onBrandSelected(brand),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Price range",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: _AppColors.inkSoft,
                ),
              ),
              Flexible(
                child: Text(
                  "\$${_liveRange.start.round()} - \$${_liveRange.end.round()}",
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: _AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
        Column(
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: _AppColors.gold,
                inactiveTrackColor: _AppColors.border,
                thumbColor: Colors.white,
                overlayColor: _AppColors.gold.withOpacity(0.15),
                rangeThumbShape: const RoundRangeSliderThumbShape(
                  enabledThumbRadius: 9,
                  elevation: 3,
                ),
                trackHeight: 4,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: RangeSlider(
                  min: widget.minPrice,
                  max: widget.maxPrice,
                  divisions: 100,
                  values: _liveRange,
                  onChanged: (values) {
                    setState(() {
                      _liveRange = values;
                    });
                  },
                  onChangeEnd: (values) {
                    widget.onPriceRangeCommitted(values);
                  },
                ),
              ),
            ),
            const SizedBox(height: 26),
          ],
        )
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// PRODUCT CARD (with live wishlist state)
// ---------------------------------------------------------------------------
class _ProductCardWithWishlist extends StatefulWidget {
  final String productId;
  final Map<String, dynamic> data;
  final double width;
  final bool featured;

  const _ProductCardWithWishlist({
    super.key,
    required this.productId,
    required this.data,
    required this.width,
    this.featured = false,
  });

  @override
  State<_ProductCardWithWishlist> createState() =>
      _ProductCardWithWishlistState();
}

class _ProductCardWithWishlistState extends State<_ProductCardWithWishlist> {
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
    final stock = (data['stock'] as num?) ?? 0;

    return StreamBuilder<DocumentSnapshot>(
      stream: _wishlistStream,
      builder: (context, wishSnapshot) {
        final isFavorite = wishSnapshot.hasData && wishSnapshot.data!.exists;

        return SizedBox(
          width: widget.width,
          child: GestureDetector(
            onTap: () {
              final watch = Watch(
                id: productId,
                name: data['name'] ?? '',
                brand: data['brand'] ?? '',
                type: data['type'] ?? '',
                price: (data['price'] as num?)?.toDouble() ?? 0,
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
            child: _watchCard(
              image: data['image'] ?? '',
              brand: data['brand'] ?? '',
              name: data['name'] ?? '',
              price: "\$${data['price']}",
              rating: (data['rating'] as num?)?.toStringAsFixed(1) ?? "4.5",
              isFavorite: isFavorite,
              inStock: stock > 0,
              featured: widget.featured,
              onFavoriteTap: () async {
                // Guest (not logged in) -> send to LoginScreen instead of
                // touching Firestore. Once they log in and come back,
                // _userId/_email get picked up fresh because this widget
                // is rebuilt with a new key by its parent StreamBuilder.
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
                    "price": data['price'],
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
            ),
          ),
        );
      },
    );
  }
}

Widget _watchCard({
  required String image,
  required String brand,
  required String name,
  required String price,
  required String rating,
  VoidCallback? onFavoriteTap,
  bool isFavorite = false,
  bool inStock = true,
  bool featured = false,
}) {
  return Container(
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
      mainAxisSize: MainAxisSize.min,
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
                  child: image.startsWith("http")
                      ? Image.network(
                          image,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.watch_outlined,
                            color: Colors.grey,
                            size: 40,
                          ),
                        )
                      : (image.isNotEmpty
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
              if (featured)
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: _AppColors.gold,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Text(
                      "FEATURED",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
              if (!inStock)
                Positioned(
                  top: featured ? 38 : 10,
                  left: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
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
              Positioned(
                top: 8,
                right: 8,
                child: GestureDetector(
                  onTap: onFavoriteTap,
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
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite ? Colors.redAccent : _AppColors.ink,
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
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      brand.toUpperCase(),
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      price,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _AppColors.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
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
  );
}

// ---------------------------------------------------------------------------
// HEADER ICON WITH BADGE (wishlist / cart)
// ---------------------------------------------------------------------------
class _HeaderIconWithBadge extends StatelessWidget {
  final IconData icon;
  final Stream<QuerySnapshot> countStream;
  final VoidCallback onTap;

  const _HeaderIconWithBadge({
    required this.icon,
    required this.countStream,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: StreamBuilder<QuerySnapshot>(
        stream: countStream,
        builder: (context, snapshot) {
          final count = snapshot.hasData ? snapshot.data!.docs.length : 0;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: _AppColors.border, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(icon, color: _AppColors.ink, size: 21),
              ),
              if (count > 0)
                Positioned(
                  top: -4,
                  right: -4,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

Widget _featureCard(
  IconData icon,
  String title,
  String subtitle,
) {
  return AspectRatio(
    aspectRatio: 0.82,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: _AppColors.gold.withOpacity(.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: _AppColors.goldDeep,
              size: 20,
            ),
          ),
          const SizedBox(height: 10),
          Flexible(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Flexible(
            child: Text(
              subtitle,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade600,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
// import 'dart:convert';
// import 'package:carousel_slider/carousel_slider.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:watchhub/models/watch.dart';
// import 'package:watchhub/screens/Users/Analog%20&%20Digital/categoryproduct.dart';
// import 'package:watchhub/screens/Users/Cart/cart_screen.dart';
// import 'package:watchhub/screens/Users/Product_Detail/product_detail_screen.dart';
// import 'package:watchhub/screens/Users/Wishlist/wishlist_screen.dart';
// import 'package:watchhub/login_screen.dart';
// import '../../../widgets/section_title.dart';
// import '../Search/search_screen.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';

// class HomeScreen extends StatefulWidget {
//   const HomeScreen({super.key});

//   @override
//   State<HomeScreen> createState() => _HomeScreenState();
// }

// class _HomeScreenState extends State<HomeScreen> {
//   final String? _uid = FirebaseAuth.instance.currentUser?.uid;

//   Stream<QuerySnapshot>? _wishlistCountStreamCache;
//   Stream<QuerySnapshot> get _wishlistCountStream {
//     return _wishlistCountStreamCache ??= FirebaseFirestore.instance
//         .collection("wishlist")
//         .where("userId", isEqualTo: _uid)
//         .snapshots();
//   }

//   Stream<QuerySnapshot>? _cartCountStreamCache;
//   Stream<QuerySnapshot> get _cartCountStream {
//     return _cartCountStreamCache ??= FirebaseFirestore.instance
//         .collection("cart")
//         .where("userId", isEqualTo: _uid)
//         .snapshots();
//   }

//   String _selectedBrand = "All Brands";
//   // ignore: prefer_final_fields
//   String _selectedCategory = "All Categories";
//   // ignore: prefer_final_fields
//   String _selectedStock = "Stock";

//   RangeValues? _priceRange;

//   Stream<QuerySnapshot>? _featuredStreamCache;
//   Stream<QuerySnapshot> get _featuredStream {
//     return _featuredStreamCache ??= FirebaseFirestore.instance
//         .collection("Product")
//         .orderBy("createdAt", descending: true)
//         .limit(5)
//         .snapshots();
//   }

//   Stream<QuerySnapshot>? _allProductsStreamCache;
//   Stream<QuerySnapshot> get _allProductsStream {
//     return _allProductsStreamCache ??=
//         FirebaseFirestore.instance.collection("Product").snapshots();
//   }

//   List<QueryDocumentSnapshot> _applyFilters(List<QueryDocumentSnapshot> docs) {
//     var filtered = docs.where((doc) {
//       final data = doc.data() as Map<String, dynamic>;
//       final brand = (data['brand'] ?? '').toString();
//       final category = (data['category'] ?? '').toString();
//       final stock = (data['stock'] as num?) ?? 0;
//       final price = ((data['price'] as num?) ?? 0).toDouble();

//       final matchesBrand =
//           _selectedBrand == 'All Brands' || brand == _selectedBrand;
//       final matchesCategory = _selectedCategory == 'All Categories' ||
//           category == _selectedCategory;
//       final matchesStock = _selectedStock == 'Stock' ||
//           (_selectedStock == 'In Stock' && stock > 0) ||
//           (_selectedStock == 'Out of Stock' && stock <= 0);
//       final matchesPrice = _priceRange == null ||
//           (price >= _priceRange!.start && price <= _priceRange!.end);

//       return matchesBrand && matchesCategory && matchesStock && matchesPrice;
//     }).toList();

//     return filtered;
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFFF7F7F9),
//       body: SafeArea(
//         child: Stack(
//           children: [
//             CustomScrollView(
//               slivers: [
//                 SliverToBoxAdapter(child: _buildHeader(context)),
//                 const SliverToBoxAdapter(
//                   child: Padding(
//                     padding: EdgeInsets.only(top: 16, bottom: 10),
//                     child: _BannerCarousel(),
//                   ),
//                 ),
//                 const SliverToBoxAdapter(
//                   child: SizedBox(height: 20),
//                 ),
//                 SliverToBoxAdapter(
//                   child: Padding(
//                     padding: const EdgeInsets.symmetric(
//                         horizontal: 18, vertical: 12),
//                     child: Row(
//                       children: [
//                         Expanded(
//                           child: GestureDetector(
//                             onTap: () {
//                               Navigator.push(
//                                 context,
//                                 MaterialPageRoute(
//                                   builder: (_) => const CategoryProductsScreen(
//                                       category: 'Analog'),
//                                 ),
//                               );
//                             },
//                             child: Container(
//                               height: 85,
//                               decoration: BoxDecoration(
//                                 borderRadius: BorderRadius.circular(18),
//                                 image: const DecorationImage(
//                                   image: NetworkImage(
//                                     "https://images.unsplash.com/photo-1547996160-81dfa63595aa?w=1200",
//                                   ),
//                                   fit: BoxFit.cover,
//                                 ),
//                               ),
//                               child: Container(
//                                 padding: const EdgeInsets.all(14),
//                                 decoration: BoxDecoration(
//                                   borderRadius: BorderRadius.circular(18),
//                                   gradient: const LinearGradient(
//                                     begin: Alignment.bottomCenter,
//                                     end: Alignment.topCenter,
//                                     colors: [
//                                       Colors.black87,
//                                       Colors.black26,
//                                     ],
//                                   ),
//                                 ),
//                                 alignment: Alignment.bottomLeft,
//                                 child: const Text(
//                                   "Analog\nWatches",
//                                   style: TextStyle(
//                                     color: Colors.white,
//                                     fontWeight: FontWeight.bold,
//                                     fontSize: 18,
//                                   ),
//                                 ),
//                               ),
//                             ),
//                           ),
//                         ),
//                         const SizedBox(width: 14),
//                         Expanded(
//                           child: GestureDetector(
//                             onTap: () {
//                               Navigator.push(
//                                 context,
//                                 MaterialPageRoute(
//                                   builder: (_) => const CategoryProductsScreen(
//                                       category: 'Digital'),
//                                 ),
//                               );
//                             },
//                             child: Container(
//                               height: 85,
//                               decoration: BoxDecoration(
//                                 borderRadius: BorderRadius.circular(18),
//                                 image: const DecorationImage(
//                                   image: NetworkImage(
//                                     "https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=1200",
//                                   ),
//                                   fit: BoxFit.cover,
//                                 ),
//                               ),
//                               child: Container(
//                                 padding: const EdgeInsets.all(14),
//                                 decoration: BoxDecoration(
//                                   borderRadius: BorderRadius.circular(18),
//                                   gradient: const LinearGradient(
//                                     begin: Alignment.bottomCenter,
//                                     end: Alignment.topCenter,
//                                     colors: [
//                                       Colors.black87,
//                                       Colors.black26,
//                                     ],
//                                   ),
//                                 ),
//                                 alignment: Alignment.bottomLeft,
//                                 child: const Text(
//                                   "Digital\nWatches",
//                                   style: TextStyle(
//                                     color: Colors.white,
//                                     fontWeight: FontWeight.bold,
//                                     fontSize: 18,
//                                   ),
//                                 ),
//                               ),
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//                 SliverToBoxAdapter(
//                   child: Padding(
//                     padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
//                     child: SectionTitle(
//                       title: 'Featured Pieces',
//                       actionLabel: 'See all',
//                       onAction: () {
//                         Navigator.push(
//                           context,
//                           MaterialPageRoute(
//                               builder: (_) => const SearchScreen()),
//                         );
//                       },
//                     ),
//                   ),
//                 ),
//                 SliverToBoxAdapter(
//                   child: StreamBuilder<QuerySnapshot>(
//                     stream: _featuredStream,
//                     builder: (context, snapshot) {
//                       if (snapshot.connectionState == ConnectionState.waiting &&
//                           !snapshot.hasData) {
//                         return const Padding(
//                           padding: EdgeInsets.all(30),
//                           child: Center(
//                             child: CircularProgressIndicator(),
//                           ),
//                         );
//                       }

//                       if (snapshot.hasError) {
//                         return const Center(
//                           child: Text("Something went wrong"),
//                         );
//                       }

//                       if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
//                         return const Center(
//                           child: Text("No Products Found"),
//                         );
//                       }

//                       final products = snapshot.data!.docs;

//                       return Padding(
//                         padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
//                         child: SizedBox(
//                           height: 290,
//                           child: ListView.builder(
//                             scrollDirection: Axis.horizontal,
//                             primary: false,
//                             physics: const BouncingScrollPhysics(),
//                             itemCount: products.length,
//                             itemBuilder: (context, index) {
//                               final doc = products[index];
//                               final data = doc.data() as Map<String, dynamic>;
//                               final productId = doc.id;

//                               return Padding(
//                                 padding: const EdgeInsets.only(right: 16),
//                                 child: _ProductCardWithWishlist(
//                                   key: ValueKey('featured_$productId'),
//                                   productId: productId,
//                                   data: data,
//                                   width: 180,
//                                 ),
//                               );
//                             },
//                           ),
//                         ),
//                       );
//                     },
//                   ),
//                 ),
//                 SliverToBoxAdapter(
//                   child: Padding(
//                     padding: const EdgeInsets.symmetric(
//                         horizontal: 20, vertical: 12),
//                     child: Row(
//                       children: [
//                         Expanded(
//                           child: _featureCard(
//                             Icons.verified_user_outlined,
//                             "100% Original",
//                             "Authentic watches",
//                           ),
//                         ),
//                         const SizedBox(width: 12),
//                         Expanded(
//                           child: _featureCard(
//                             Icons.local_shipping_outlined,
//                             "Free Shipping",
//                             "Free delivery",
//                           ),
//                         ),
//                         const SizedBox(width: 12),
//                         Expanded(
//                           child: _featureCard(
//                             Icons.refresh,
//                             "Easy Returns",
//                             "7 days easy",
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//                 SliverToBoxAdapter(
//                   child: Padding(
//                     padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
//                     child: SectionTitle(title: 'Shop by Brands'),
//                   ),
//                 ),
//                 SliverToBoxAdapter(
//                   child: StreamBuilder<QuerySnapshot>(
//                     stream: _allProductsStream,
//                     builder: (context, snapshot) {
//                       if (!snapshot.hasData) {
//                         return const Padding(
//                           padding: EdgeInsets.symmetric(vertical: 20),
//                           child: Center(child: CircularProgressIndicator()),
//                         );
//                       }

//                       final docs = snapshot.data!.docs;

//                       final Set<String> brandSet = {"All Brands"};
//                       double minPrice = 0;
//                       double maxPrice = 0;

//                       for (var doc in docs) {
//                         final data = doc.data() as Map<String, dynamic>;

//                         final brand = (data["brand"] ?? "").toString().trim();
//                         if (brand.isNotEmpty) {
//                           brandSet.add(brand);
//                         }

//                         final price = ((data["price"] as num?) ?? 0).toDouble();
//                         if (price < minPrice) minPrice = price;
//                         if (price > maxPrice) maxPrice = price;
//                       }

//                       if (minPrice == double.infinity) minPrice = 0;
//                       if (maxPrice <= minPrice) maxPrice = minPrice + 1;

//                       _priceRange ??= RangeValues(minPrice, maxPrice);
//                       final currentRange = RangeValues(
//                         _priceRange!.start.clamp(minPrice, maxPrice),
//                         _priceRange!.end.clamp(minPrice, maxPrice),
//                       );

//                       return _FilterControls(
//                         key: ValueKey(
//                             'filters_${minPrice}_${maxPrice}_${brandSet.length}'),
//                         brands: brandSet.toList(),
//                         selectedBrand: _selectedBrand,
//                         minPrice: minPrice,
//                         maxPrice: maxPrice,
//                         initialRange: currentRange,
//                         onBrandSelected: (brand) {
//                           setState(() {
//                             _selectedBrand = brand;
//                           });
//                         },
//                         onPriceRangeCommitted: (range) {
//                           setState(() {
//                             _priceRange = range;
//                           });
//                         },
//                       );
//                     },
//                   ),
//                 ),
//                 const SliverToBoxAdapter(
//                   child: SizedBox(height: 10),
//                 ),
//                 SliverToBoxAdapter(
//                   child: StreamBuilder<QuerySnapshot>(
//                     stream: _allProductsStream,
//                     builder: (context, snapshot) {
//                       if (snapshot.connectionState == ConnectionState.waiting &&
//                           !snapshot.hasData) {
//                         return const Padding(
//                           padding: EdgeInsets.all(30),
//                           child: Center(
//                             child: CircularProgressIndicator(),
//                           ),
//                         );
//                       }

//                       if (snapshot.hasError) {
//                         return const Center(
//                           child: Text("Something went wrong"),
//                         );
//                       }

//                       if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
//                         return const Center(
//                           child: Text("No Products Found"),
//                         );
//                       }

//                       final products = _applyFilters(snapshot.data!.docs);

//                       if (products.isEmpty) {
//                         return const Padding(
//                           padding: EdgeInsets.symmetric(vertical: 40),
//                           child: Center(
//                             child: Text("No products match these filters"),
//                           ),
//                         );
//                       }

//                       return Padding(
//                         padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
//                         child: Wrap(
//                           spacing: 16,
//                           runSpacing: 16,
//                           children: products.map((doc) {
//                             final data = doc.data() as Map<String, dynamic>;
//                             final productId = doc.id;
//                             return _ProductCardWithWishlist(
//                               key: ValueKey('all_$productId'),
//                               productId: productId,
//                               data: data,
//                               width:
//                                   (MediaQuery.of(context).size.width - 56) / 2,
//                             );
//                           }).toList(),
//                         ),
//                       );
//                     },
//                   ),
//                 ),
//                 // Extra space so content isn't hidden behind the fixed offer banner
//                 const SliverToBoxAdapter(
//                   child: SizedBox(height: 120),
//                 ),
//               ],
//             ),
//             // Offer banner - stuck right above the bottom bar
//             Positioned(
//               left: 0,
//               right: 0,
//               bottom: 0,
//               child: _buildOfferBanner(),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildHeader(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
//       child: Column(
//         children: [
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Container(
//                     padding: const EdgeInsets.all(9),
//                     decoration: BoxDecoration(
//                       gradient: const LinearGradient(
//                         colors: [
//                           Color.fromARGB(255, 145, 142, 136),
//                           Color(0xFFC98A00)
//                         ],
//                       ),
//                       shape: BoxShape.circle,
//                       boxShadow: [
//                         BoxShadow(
//                           // ignore: deprecated_member_use
//                           color: const Color.fromARGB(255, 145, 142, 136)
//                               // ignore: deprecated_member_use
//                               .withOpacity(0.45),
//                           blurRadius: 14,
//                           spreadRadius: 1,
//                         ),
//                       ],
//                     ),
//                     child: const Icon(
//                       Icons.watch_rounded,
//                       color: Colors.black,
//                       size: 30,
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   ShaderMask(
//                     shaderCallback: (bounds) => const LinearGradient(
//                       colors: [Colors.black, Color(0xFF5A5A5A)],
//                     ).createShader(bounds),
//                     child: const Text(
//                       "WatchHub",
//                       style: TextStyle(
//                         color: Colors.white,
//                         fontSize: 26,
//                         fontWeight: FontWeight.w800,
//                         letterSpacing: 0.8,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//               Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   _HeaderIconWithBadge(
//                     icon: Icons.favorite_border,
//                     countStream: _wishlistCountStream,
//                     onTap: () {
//                       Navigator.push(
//                         context,
//                         MaterialPageRoute(
//                             builder: (_) => const WishlistScreen()),
//                       );
//                     },
//                   ),
//                   const SizedBox(width: 10),
//                   _HeaderIconWithBadge(
//                     icon: Icons.shopping_bag_outlined,
//                     countStream: _cartCountStream,
//                     onTap: () {
//                       Navigator.push(
//                         context,
//                         MaterialPageRoute(builder: (_) => CartScreen()),
//                       );
//                     },
//                   ),
//                 ],
//               ),
//             ],
//           ),
//           const SizedBox(height: 30),
//           GestureDetector(
//             onTap: () => Navigator.push(
//               context,
//               MaterialPageRoute(
//                 builder: (_) => const SearchScreen(),
//               ),
//             ),
//             child: Container(
//               padding: const EdgeInsets.symmetric(
//                 horizontal: 16,
//                 vertical: 14,
//               ),
//               decoration: BoxDecoration(
//                 color: Colors.grey.shade100,
//                 borderRadius: BorderRadius.circular(16),
//                 border: Border.all(
//                   color: Colors.grey.shade600,
//                   width: 1.0,
//                 ),
//               ),
//               child: const Row(
//                 children: [
//                   Icon(
//                     Icons.search,
//                     color: Colors.black,
//                     size: 20,
//                   ),
//                   SizedBox(width: 10),
//                   Text(
//                     'Search brand, style, or type',
//                     style: TextStyle(
//                       color: Colors.black54,
//                       fontSize: 14,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildOfferBanner() {
//     return Container(
//       margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
//       decoration: BoxDecoration(
//         color: const Color(0xFF1E1E1E),
//         borderRadius: BorderRadius.circular(18),
//         boxShadow: [
//           BoxShadow(
//             // ignore: deprecated_member_use
//             color: Colors.black.withOpacity(0.20),
//             blurRadius: 12,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Row(
//         children: [
//           // Offer Icon
//           Container(
//             width: 48,
//             height: 48,
//             decoration: BoxDecoration(
//               color: const Color(0xFFD4A017),
//               borderRadius: BorderRadius.circular(14),
//             ),
//             child: const Icon(
//               Icons.percent,
//               color: Colors.black,
//               size: 28,
//             ),
//           ),

//           const SizedBox(width: 14),

//           // Text
//           const Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Text(
//                   "Special Offer!",
//                   style: TextStyle(
//                     color: Colors.white,
//                     fontSize: 17,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//                 SizedBox(height: 4),
//                 Text(
//                   "Up to 20% off on\nselected watches",
//                   style: TextStyle(
//                     color: Colors.white70,
//                     fontSize: 13,
//                     height: 1.4,
//                   ),
//                 ),
//               ],
//             ),
//           ),

//           const SizedBox(width: 10),

//           ElevatedButton(
//             onPressed: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) => const CategoryProductsScreen(category: 'Analog',),
//                 ),
//               );
//             },
//             style: ElevatedButton.styleFrom(
//               backgroundColor: const Color(0xFFD4A017),
//               foregroundColor: Colors.black,
//               elevation: 0,
//               padding: const EdgeInsets.symmetric(
//                 horizontal: 18,
//                 vertical: 12,
//               ),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(30),
//               ),
//             ),
//             child: const Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Text(
//                   "Shop Now",
//                   style: TextStyle(fontWeight: FontWeight.bold),
//                 ),
//                 SizedBox(width: 4),
//                 Icon(Icons.arrow_forward, size: 16),
//               ],
//             ),
//           )
//         ],
//       ),
//     );
//   }
// }

// class _BannerCarousel extends StatefulWidget {
//   const _BannerCarousel();

//   @override
//   State<_BannerCarousel> createState() => _BannerCarouselState();
// }

// class _BannerCarouselState extends State<_BannerCarousel> {
//   int _currentBanner = 0;

//   static const List<String> _bannerImages = [
//     'https://images.unsplash.com/photo-1547996160-81dfa63595aa?w=800',
//     'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=800',
//     'https://images.unsplash.com/photo-1434056886845-dac89ffe9b56?w=800',
//   ];

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       children: [
//         CarouselSlider.builder(
//           itemCount: _bannerImages.length,
//           options: CarouselOptions(
//             height: 220,
//             viewportFraction: 1.0,
//             enlargeCenterPage: false,
//             autoPlay: true,
//             autoPlayInterval: const Duration(seconds: 3),
//             autoPlayAnimationDuration: const Duration(milliseconds: 700),
//             onPageChanged: (index, reason) {
//               setState(() {
//                 _currentBanner = index;
//               });
//             },
//           ),
//           itemBuilder: (context, index, realIndex) {
//             return Container(
//               width: double.infinity,
//               margin: const EdgeInsets.symmetric(horizontal: 18),
//               decoration: BoxDecoration(
//                 borderRadius: BorderRadius.circular(22),
//                 image: DecorationImage(
//                   image: NetworkImage(_bannerImages[index]),
//                   fit: BoxFit.cover,
//                 ),
//               ),
//               child: Container(
//                 padding: const EdgeInsets.all(18),
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(22),
//                   gradient: LinearGradient(
//                     begin: Alignment.bottomCenter,
//                     end: Alignment.topCenter,
//                     colors: [
//                       // ignore: deprecated_member_use
//                       Colors.black.withOpacity(.70),
//                       // ignore: deprecated_member_use
//                       Colors.black.withOpacity(.20),
//                       Colors.transparent,
//                     ],
//                   ),
//                 ),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   mainAxisAlignment: MainAxisAlignment.end,
//                   children: [
//                     const Text(
//                       "Premium Collection",
//                       style: TextStyle(
//                         color: Colors.white70,
//                         fontSize: 13,
//                       ),
//                     ),
//                     const SizedBox(height: 4),
//                     const Text(
//                       "Luxury Watches",
//                       style: TextStyle(
//                         color: Colors.white,
//                         fontSize: 30,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                     const SizedBox(height: 14),
//                     Container(
//                       padding: const EdgeInsets.symmetric(
//                         horizontal: 22,
//                         vertical: 10,
//                       ),
//                       decoration: BoxDecoration(
//                         color: Colors.amber,
//                         borderRadius: BorderRadius.circular(30),
//                       ),
//                       child: const Text(
//                         "Shop Now",
//                         style: TextStyle(
//                           color: Colors.black,
//                           fontWeight: FontWeight.bold,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             );
//           },
//         ),
//         const SizedBox(height: 12),
//         Row(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: List.generate(
//             _bannerImages.length,
//             (index) => AnimatedContainer(
//               duration: const Duration(milliseconds: 300),
//               margin: const EdgeInsets.symmetric(horizontal: 3),
//               width: _currentBanner == index ? 18 : 7,
//               height: 7,
//               decoration: BoxDecoration(
//                 color: _currentBanner == index
//                     ? Colors.amber
//                     : Colors.grey.shade400,
//                 borderRadius: BorderRadius.circular(20),
//               ),
//             ),
//           ),
//         ),
//       ],
//     );
//   }
// }

// class _FilterControls extends StatefulWidget {
//   final List<String> brands;
//   final String selectedBrand;
//   final double minPrice;
//   final double maxPrice;
//   final RangeValues initialRange;
//   final ValueChanged<String> onBrandSelected;
//   final ValueChanged<RangeValues> onPriceRangeCommitted;

//   const _FilterControls({
//     super.key,
//     required this.brands,
//     required this.selectedBrand,
//     required this.minPrice,
//     required this.maxPrice,
//     required this.initialRange,
//     required this.onBrandSelected,
//     required this.onPriceRangeCommitted,
//   });

//   @override
//   State<_FilterControls> createState() => _FilterControlsState();
// }

// class _FilterControlsState extends State<_FilterControls> {
//   late RangeValues _liveRange = widget.initialRange;

//   Widget _buildBrandChip({
//     required String label,
//     required bool selected,
//     required VoidCallback onTap,
//     bool showCheck = false,
//   }) {
//     return GestureDetector(
//       onTap: onTap,
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 200),
//         margin: const EdgeInsets.only(right: 10),
//         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
//         decoration: BoxDecoration(
//           color: selected ? Colors.black : Colors.white,
//           borderRadius: BorderRadius.circular(30),
//           border: Border.all(
//             color: selected ? Colors.black : Colors.grey.shade300,
//           ),
//           boxShadow: selected
//               ? [
//                   BoxShadow(
//                     // ignore: deprecated_member_use
//                     color: Colors.black.withOpacity(0.18),
//                     blurRadius: 8,
//                     offset: const Offset(0, 3),
//                   ),
//                 ]
//               : null,
//         ),
//         child: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             if (selected && showCheck) ...[
//               const Icon(Icons.check_circle,
//                   size: 15, color: Color(0xFFFFD65C)),
//               const SizedBox(width: 6),
//             ],
//             Text(
//               label,
//               style: TextStyle(
//                 color: selected ? Colors.white : Colors.black87,
//                 fontWeight: FontWeight.w600,
//                 fontSize: 13,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         SizedBox(
//           height: 44,
//           child: ListView.builder(
//             scrollDirection: Axis.horizontal,
//             primary: false,
//             physics: const BouncingScrollPhysics(),
//             padding: const EdgeInsets.symmetric(horizontal: 20),
//             itemCount: widget.brands.length,
//             itemBuilder: (context, index) {
//               final brand = widget.brands[index];
//               final selected = widget.selectedBrand == brand;
//               return _buildBrandChip(
//                 label: brand == "All Brands" ? "All" : brand,
//                 selected: selected,
//                 showCheck: brand == "All Brands",
//                 onTap: () => widget.onBrandSelected(brand),
//               );
//             },
//           ),
//         ),
//         const SizedBox(height: 14),
//         Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 20),
//           child: Text(
//             "Price: \$${_liveRange.start.round()} - \$${_liveRange.end.round()}",
//             style: const TextStyle(
//               fontWeight: FontWeight.w600,
//               fontSize: 13,
//               color: Colors.black87,
//             ),
//           ),
//         ),
//         Column(
//           children: [
//             SliderTheme(
//               data: SliderTheme.of(context).copyWith(
//                 activeTrackColor: Colors.black,
//                 inactiveTrackColor: Colors.black,
//                 thumbColor: Colors.black,
//                 overlayColor: Colors.transparent,
//                 overlayShape: SliderComponentShape.noOverlay,
//                 rangeThumbShape: const RoundRangeSliderThumbShape(
//                   enabledThumbRadius: 8,
//                 ),
//                 trackHeight: 3,
//               ),
//               child: Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 12),
//                 child: RangeSlider(
//                   min: widget.minPrice,
//                   max: widget.maxPrice,
//                   divisions: 100,
//                   values: _liveRange,
//                   onChanged: (values) {
//                     setState(() {
//                       _liveRange = values;
//                     });
//                   },
//                   onChangeEnd: (values) {
//                     widget.onPriceRangeCommitted(values);
//                   },
//                 ),
//               ),
//             ),
//             const SizedBox(height: 30),
//           ],
//         )
//       ],
//     );
//   }
// }

// class _ProductCardWithWishlist extends StatefulWidget {
//   final String productId;
//   final Map<String, dynamic> data;
//   final double width;

//   const _ProductCardWithWishlist({
//     super.key,
//     required this.productId,
//     required this.data,
//     required this.width,
//   });

//   @override
//   State<_ProductCardWithWishlist> createState() =>
//       _ProductCardWithWishlistState();
// }

// class _ProductCardWithWishlistState extends State<_ProductCardWithWishlist> {
//   Stream<DocumentSnapshot>? _wishlistStreamCache;
//   String? _userId;
//   String? _email;

//   @override
//   void initState() {
//     super.initState();
//     final user = FirebaseAuth.instance.currentUser;
//     _userId = user?.uid;
//     _email = user?.email;
//   }

//   Stream<DocumentSnapshot> get _wishlistStream {
//     return _wishlistStreamCache ??= FirebaseFirestore.instance
//         .collection("wishlist")
//         .doc("${_userId}_${widget.productId}")
//         .snapshots();
//   }

//   @override
//   Widget build(BuildContext context) {
//     final data = widget.data;
//     final productId = widget.productId;

//     return StreamBuilder<DocumentSnapshot>(
//       stream: _wishlistStream,
//       builder: (context, wishSnapshot) {
//         final isFavorite = wishSnapshot.hasData && wishSnapshot.data!.exists;

//         return SizedBox(
//           width: widget.width,
//           child: GestureDetector(
//             onTap: () {
//               final watch = Watch(
//                 id: productId,
//                 name: data['name'] ?? '',
//                 brand: data['brand'] ?? '',
//                 type: data['type'] ?? '',
//                 price: (data['price'] as num?)?.toDouble() ?? 0,
//                 imageUrl: data['image'] ?? '',
//                 gallery: data['gallery'] != null
//                     ? List<String>.from(data['gallery'])
//                     : [],
//                 description: data['description'] ?? '',
//                 specifications: data['specifications'] != null
//                     ? Map<String, String>.from(data['specifications'])
//                     : {},
//                 stock: data['stock'] ?? 0,
//                 rating: (data['rating'] as num?)?.toDouble() ?? 4.5,
//                 reviewCount: data['reviewCount'] ?? 0,
//                 isFeatured: data['isFeatured'] ?? false,
//               );

//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (_) => ProductDetailScreen(watch: watch),
//                 ),
//               );
//             },
//             child: _watchCard(
//               image: data['image'] ?? '',
//               brand: data['brand'] ?? '',
//               name: data['name'] ?? '',
//               price: "\$${data['price']}",
//               rating: "4.5",
//               isFavorite: isFavorite,
//               onFavoriteTap: () async {
//                 // Guest (not logged in) -> send to LoginScreen instead of
//                 // touching Firestore. Once they log in and come back,
//                 // _userId/_email get picked up fresh because this widget
//                 // is rebuilt with a new key by its parent StreamBuilder.
//                 if (_userId == null) {
//                   Navigator.push(
//                     context,
//                     MaterialPageRoute(
//                       builder: (_) => const LoginScreen(),
//                     ),
//                   );
//                   return;
//                 }

//                 final wishlistRef = FirebaseFirestore.instance
//                     .collection("wishlist")
//                     .doc("${_userId}_$productId");

//                 if (isFavorite) {
//                   await wishlistRef.delete();

//                   if (context.mounted) {
//                     ScaffoldMessenger.of(context).showSnackBar(
//                       const SnackBar(
//                         content: Text("Removed from wishlist"),
//                       ),
//                     );
//                   }
//                 } else {
//                   await wishlistRef.set({
//                     "userId": _userId,
//                     "email": _email,
//                     "productId": productId,
//                     "image": data['image'] ?? '',
//                     "brand": data['brand'] ?? '',
//                     "name": data['name'] ?? '',
//                     "price": data['price'],
//                     "addedAt": FieldValue.serverTimestamp(),
//                   });

//                   if (context.mounted) {
//                     ScaffoldMessenger.of(context).showSnackBar(
//                       const SnackBar(
//                         content: Text("Added to wishlist"),
//                       ),
//                     );
//                   }
//                 }
//               },
//             ),
//           ),
//         );
//       },
//     );
//   }
// }

// Widget _watchCard({
//   required String image,
//   required String brand,
//   required String name,
//   required String price,
//   required String rating,
//   VoidCallback? onFavoriteTap,
//   bool isFavorite = false,
// }) {
//   return Container(
//     width: 175,
//     decoration: BoxDecoration(
//       color: Colors.white,
//       borderRadius: BorderRadius.circular(22),
//       boxShadow: const [
//         BoxShadow(
//           color: Colors.black12,
//           blurRadius: 8,
//           offset: Offset(0, 3),
//         ),
//       ],
//     ),
//     child: Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Stack(
//           children: [
//             ClipRRect(
//               borderRadius: const BorderRadius.vertical(
//                 top: Radius.circular(22),
//               ),
//               child: image.startsWith("http")
//                   ? Image.network(
//                       image,
//                       height: 170,
//                       width: double.infinity,
//                       fit: BoxFit.cover,
//                     )
//                   : Image.memory(
//                       base64Decode(image),
//                       height: 170,
//                       width: double.infinity,
//                       fit: BoxFit.cover,
//                     ),
//             ),
//             Positioned(
//               top: 10,
//               right: 10,
//               child: CircleAvatar(
//                 radius: 16,
//                 backgroundColor: Colors.white,
//                 child: IconButton(
//                   padding: EdgeInsets.zero,
//                   constraints: const BoxConstraints(),
//                   icon: Icon(
//                     isFavorite ? Icons.favorite : Icons.favorite_border,
//                     color: isFavorite ? Colors.red : Colors.black,
//                     size: 18,
//                   ),
//                   onPressed: onFavoriteTap,
//                 ),
//               ),
//             ),
//           ],
//         ),
//         Padding(
//           padding: const EdgeInsets.fromLTRB(10, 10, 10, 30),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 brand,
//                 style: const TextStyle(
//                   color: Color(0xFFC98A00),
//                   fontWeight: FontWeight.bold,
//                   fontSize: 15,
//                 ),
//               ),
//               const SizedBox(height: 4),
//               Text(
//                 name,
//                 maxLines: 1,
//                 overflow: TextOverflow.ellipsis,
//                 style: const TextStyle(
//                   color: Colors.black,
//                   fontSize: 14,
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//               const SizedBox(height: 8),
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Text(
//                     price,
//                     style: const TextStyle(
//                       color: Colors.black,
//                       fontWeight: FontWeight.bold,
//                       fontSize: 14,
//                     ),
//                   ),
//                   Row(
//                     children: [
//                       const Icon(
//                         Icons.star,
//                         color: Color(0xFFC98A00),
//                         size: 12,
//                       ),
//                       const SizedBox(width: 3),
//                       Text(rating),
//                     ],
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ],
//     ),
//   );
// }

// class _HeaderIconWithBadge extends StatelessWidget {
//   final IconData icon;
//   final Stream<QuerySnapshot> countStream;
//   final VoidCallback onTap;

//   const _HeaderIconWithBadge({
//     required this.icon,
//     required this.countStream,
//     required this.onTap,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: onTap,
//       child: StreamBuilder<QuerySnapshot>(
//         stream: countStream,
//         builder: (context, snapshot) {
//           final count = snapshot.hasData ? snapshot.data!.docs.length : 0;

//           return Stack(
//             clipBehavior: Clip.none,
//             children: [
//               Container(
//                 padding: const EdgeInsets.all(9),
//                 decoration: BoxDecoration(
//                   color: Colors.white,
//                   shape: BoxShape.circle,
//                   boxShadow: const [
//                     BoxShadow(
//                       color: Colors.black12,
//                       blurRadius: 6,
//                       offset: Offset(0, 2),
//                     ),
//                   ],
//                 ),
//                 child: Icon(icon, color: Colors.black, size: 22),
//               ),
//               if (count > 0)
//                 Positioned(
//                   top: -4,
//                   right: -4,
//                   child: Container(
//                     padding: const EdgeInsets.all(4),
//                     constraints: const BoxConstraints(
//                       minWidth: 18,
//                       minHeight: 18,
//                     ),
//                     decoration: const BoxDecoration(
//                       color: Colors.red,
//                       shape: BoxShape.circle,
//                     ),
//                     child: Text(
//                       count > 99 ? '99+' : '$count',
//                       textAlign: TextAlign.center,
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 10,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//                 ),
//             ],
//           );
//         },
//       ),
//     );
//   }
// }

// Widget _featureCard(
//   IconData icon,
//   String title,
//   String subtitle,
// ) {
//   return Container(
//     height: 125,
//     padding: const EdgeInsets.symmetric(
//       horizontal: 10,
//       vertical: 14,
//     ),
//     decoration: BoxDecoration(
//       color: Colors.white,
//       borderRadius: BorderRadius.circular(18),
//       boxShadow: [
//         BoxShadow(
//           color: Colors.black.withOpacity(0.05),
//           blurRadius: 10,
//           offset: const Offset(0, 4),
//         ),
//       ],
//     ),
//     child: Column(
//       mainAxisAlignment: MainAxisAlignment.center,
//       children: [
//         Container(
//           height: 42,
//           width: 42,
//           decoration: BoxDecoration(
//             color: const Color.fromARGB(255, 255, 253, 247),
//             borderRadius: BorderRadius.circular(12),
//           ),
//           child: Icon(
//             icon,
//             color: const Color.fromARGB(255, 0, 0, 0),
//             size: 22,
//           ),
//         ),
//         const SizedBox(height: 12),
//         Text(
//           title,
//           textAlign: TextAlign.center,
//           maxLines: 1,
//           overflow: TextOverflow.ellipsis,
//           style: const TextStyle(
//             fontSize: 15,
//             fontWeight: FontWeight.w700,
//             color: Color(0xff4A4A4A),
//           ),
//         ),
//         const SizedBox(height: 6),
//         Text(
//           subtitle,
//           textAlign: TextAlign.center,
//           maxLines: 2,
//           overflow: TextOverflow.ellipsis,
//           style: TextStyle(
//             fontSize: 11,
//             color: Colors.grey.shade600,
//             height: 1.3,
//           ),
//         ),
//       ],
//     ),
//   );
// }
