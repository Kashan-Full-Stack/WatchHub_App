import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:watchhub/models/watch.dart';
import 'package:watchhub/screens/Users/Product_Detail/product_detail_screen.dart';
import '../../../login_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

enum _PriceSort { none, lowToHigh, highToLow }

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();

  String _query = '';
  String _brandFilter = 'All Brands';
  String _categoryFilter = 'All Categories';
  String _stockFilter = 'Stock';
  _PriceSort _priceSort = _PriceSort.none;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<QueryDocumentSnapshot> _applyFilters(List<QueryDocumentSnapshot> docs) {
    var filtered = docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final name = (data['name'] ?? '').toString().toLowerCase();
      final brand = (data['brand'] ?? '').toString();
      final category = (data['category'] ?? '').toString();
      final stock = (data['stock'] as num?) ?? 0;

      final matchesQuery = _query.isEmpty ||
          name.contains(_query.toLowerCase()) ||
          brand.toLowerCase().contains(_query.toLowerCase()) ||
          category.toLowerCase().contains(_query.toLowerCase());
      final matchesBrand =
          _brandFilter == 'All Brands' || brand == _brandFilter;
      final matchesCategory =
          _categoryFilter == 'All Categories' || category == _categoryFilter;
      final matchesStock = _stockFilter == 'Stock' ||
          (_stockFilter == 'In Stock' && stock > 0) ||
          (_stockFilter == 'Out of Stock' && stock <= 0);

      return matchesQuery && matchesBrand && matchesCategory && matchesStock;
    }).toList();

    if (_priceSort == _PriceSort.lowToHigh) {
      filtered.sort((a, b) {
        final pa = ((a.data() as Map<String, dynamic>)['price'] as num?) ?? 0;
        final pb = ((b.data() as Map<String, dynamic>)['price'] as num?) ?? 0;
        return pa.compareTo(pb);
      });
    } else if (_priceSort == _PriceSort.highToLow) {
      filtered.sort((a, b) {
        final pa = ((a.data() as Map<String, dynamic>)['price'] as num?) ?? 0;
        final pb = ((b.data() as Map<String, dynamic>)['price'] as num?) ?? 0;
        return pb.compareTo(pa);
      });
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    // ---- RESPONSIVE HELPERS ----
    final screenWidth = MediaQuery.of(context).size.width;
    final horizontalPadding = screenWidth < 340 ? 12.0 : 20.0;
    final searchFontScale = screenWidth < 340 ? 0.9 : 1.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Discover')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                  horizontalPadding, 0, horizontalPadding, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      onChanged: (value) =>
                          setState(() => _query = value.trim()),
                      style: TextStyle(fontSize: 15 * searchFontScale),
                      decoration: InputDecoration(
                        hintText: 'Search watches, brands...',
                        hintStyle: TextStyle(fontSize: 14 * searchFontScale),
                        prefixIcon: const Icon(Icons.search),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => _openFilterSheet(context),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child:
                          const Icon(Icons.tune_rounded, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('Product')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                        child: Text('Something went wrong: ${snapshot.error}'));
                  }

                  final allDocs = snapshot.data?.docs ?? [];
                  final results = _applyFilters(allDocs);

                  return Column(
                    children: [
                      Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: horizontalPadding),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '${results.length} result${results.length == 1 ? '' : 's'}',
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 13),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: results.isEmpty
                            ? const _EmptyResults()
                            : LayoutBuilder(
                                builder: (context, constraints) {
                                  // Decide how many columns fit based on
                                  // available width so the grid adapts to
                                  // ANY phone / tablet screen automatically.
                                  const minCardWidth = 150.0;
                                  int crossAxisCount =
                                      (constraints.maxWidth / minCardWidth)
                                          .floor();
                                  if (crossAxisCount < 2) crossAxisCount = 2;
                                  if (crossAxisCount > 4) crossAxisCount = 4;

                                  final spacing = 16.0;
                                  final cardWidth = (constraints.maxWidth -
                                          (horizontalPadding * 2) -
                                          (spacing * (crossAxisCount - 1))) /
                                      crossAxisCount;

                                  // image is a square (AspectRatio 1) so its
                                  // height == cardWidth. Reserve extra space
                                  // for the text block below the image so it
                                  // never overflows regardless of card width.
                                  const textBlockHeight = 92.0;
                                  final cardHeight =
                                      cardWidth + textBlockHeight;
                                  final aspectRatio = cardWidth / cardHeight;

                                  return GridView.builder(
                                    padding: EdgeInsets.fromLTRB(
                                        horizontalPadding,
                                        0,
                                        horizontalPadding,
                                        24),
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: crossAxisCount,
                                      mainAxisSpacing: spacing,
                                      crossAxisSpacing: spacing,
                                      childAspectRatio: aspectRatio,
                                    ),
                                    itemCount: results.length,
                                    itemBuilder: (context, index) {
                                      final doc = results[index];
                                      final data =
                                          doc.data() as Map<String, dynamic>;
                                      return _SearchResultCard(
                                        productId: doc.id,
                                        data: data,
                                      );
                                    },
                                  );
                                },
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance.collection('Product').snapshots(),
              builder: (context, snapshot) {
                final docs = snapshot.data?.docs ?? [];
                final Set<String> brandSet = {'All Brands'};
                final Set<String> categorySet = {'All Categories'};

                for (final doc in docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final brand = (data['brand'] ?? '').toString().trim();
                  final category = (data['category'] ?? '').toString().trim();
                  if (brand.isNotEmpty) brandSet.add(brand);
                  if (category.isNotEmpty) categorySet.add(category);
                }

                // Cap the sheet height so it's fully usable/scrollable on
                // small-height devices too (short phones, landscape, etc.)
                final maxSheetHeight =
                    MediaQuery.of(sheetContext).size.height * 0.85;

                return ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: maxSheetHeight),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      20,
                      20,
                      MediaQuery.of(sheetContext).viewInsets.bottom + 24,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Filters & Sort',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _brandFilter = 'All Brands';
                                  _categoryFilter = 'All Categories';
                                  _stockFilter = 'Stock';
                                  _priceSort = _PriceSort.none;
                                });
                                setSheetState(() {});
                              },
                              child: const Text('Reset'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text('Brand',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: brandSet.map((b) {
                            final selected = _brandFilter == b;
                            return ChoiceChip(
                              label: Text(b),
                              selected: selected,
                              selectedColor: Colors.black,
                              labelStyle: TextStyle(
                                color: selected ? Colors.white : Colors.black,
                              ),
                              onSelected: (_) {
                                setState(() => _brandFilter = b);
                                setSheetState(() {});
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),
                        const Text('Category',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: categorySet.map((c) {
                            final selected = _categoryFilter == c;
                            return ChoiceChip(
                              label: Text(c),
                              selected: selected,
                              selectedColor: Colors.black,
                              labelStyle: TextStyle(
                                color: selected ? Colors.white : Colors.black,
                              ),
                              onSelected: (_) {
                                setState(() => _categoryFilter = c);
                                setSheetState(() {});
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),
                        const Text('Stock',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children:
                              ['Stock', 'In Stock', 'Out of Stock'].map((s) {
                            final selected = _stockFilter == s;
                            return ChoiceChip(
                              label: Text(s),
                              selected: selected,
                              selectedColor: Colors.black,
                              labelStyle: TextStyle(
                                color: selected ? Colors.white : Colors.black,
                              ),
                              onSelected: (_) {
                                setState(() => _stockFilter = s);
                                setSheetState(() {});
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),
                        const Text('Sort by price',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _sortChip(setSheetState, 'None', _PriceSort.none),
                            _sortChip(setSheetState, 'Low to High',
                                _PriceSort.lowToHigh),
                            _sortChip(setSheetState, 'High to Low',
                                _PriceSort.highToLow),
                          ],
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            child: const Text('Show results'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _sortChip(StateSetter setSheetState, String label, _PriceSort option) {
    final selected = _priceSort == option;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: Colors.amber,
      labelStyle: TextStyle(
        color: Colors.black,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
      ),
      onSelected: (_) {
        setState(() => _priceSort = option);
        setSheetState(() {});
      },
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.search_off_rounded, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          const Text('No watches found',
              style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text(
            'Try adjusting your search or filters.',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _SearchResultCard extends StatelessWidget {
  final String productId;
  final Map<String, dynamic> data;

  const _SearchResultCard({required this.productId, required this.data});

  Future<void> _onFavoriteTap(
    BuildContext context, {
    required String? userId,
    required bool isFavorite,
  }) async {
    // Guest -> LoginScreen instead of touching Firestore.
    if (userId == null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }

    final wishlistRef = FirebaseFirestore.instance
        .collection('wishlist')
        .doc('${userId}_$productId');

    if (isFavorite) {
      await wishlistRef.delete();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Removed from wishlist')),
        );
      }
    } else {
      await wishlistRef.set({
        'userId': userId,
        'email': FirebaseAuth.instance.currentUser?.email,
        'productId': productId,
        'image': data['image'] ?? '',
        'brand': data['brand'] ?? '',
        'name': data['name'] ?? '',
        'price': data['price'],
        'addedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Added to wishlist')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    final rating = (data['rating'] as num?)?.toDouble() ?? 4.5;

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('wishlist')
          .doc('${userId}_$productId')
          .snapshots(),
      builder: (context, wishSnapshot) {
        final isFavorite = wishSnapshot.hasData && wishSnapshot.data!.exists;

        return GestureDetector(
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
              rating: rating,
              reviewCount: data['reviewCount'] ?? 0,
              isFeatured: data['isFeatured'] ?? false,
            );

            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => ProductDetailScreen(watch: watch)),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(
                    color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
              ],
            ),
            // mainAxisSize.min + Flexible below means the card lays itself
            // out based on whatever height the grid gives it — no fixed
            // pixel heights anywhere, so it can't overflow on any screen.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image + heart icon (square, scales with card width)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(22)),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Builder(
                          builder: (_) {
                            final image = (data['image'] ?? '').toString();

                            if (image.isEmpty) {
                              return Container(
                                width: double.infinity,
                                color: Colors.grey.shade200,
                                child: const Icon(Icons.watch),
                              );
                            }

                            if (image.startsWith('http')) {
                              return Image.network(
                                image,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stack) =>
                                    Container(
                                  color: Colors.grey.shade200,
                                  child: const Icon(Icons.watch),
                                ),
                              );
                            }

                            try {
                              return Image.memory(
                                base64Decode(image),
                                width: double.infinity,
                                fit: BoxFit.cover,
                              );
                            } catch (_) {
                              return Container(
                                width: double.infinity,
                                color: Colors.grey.shade200,
                                child: const Icon(Icons.watch),
                              );
                            }
                          },
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () => _onFavoriteTap(
                          context,
                          userId: userId,
                          isFavorite: isFavorite,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: Colors.black12, blurRadius: 4),
                            ],
                          ),
                          child: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite ? Colors.red : Colors.black,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Details
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Brand + rating row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                (data['brand'] ?? '').toString().toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFC98A00),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.star_rounded,
                                    color: Color(0xFFC98A00), size: 15),
                                const SizedBox(width: 2),
                                Text(
                                  rating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                        // Name
                        Text(
                          (data['name'] ?? '').toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13),
                        ),

                        // Price + arrow button row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                '\$${data['price']}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Colors.black,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.arrow_forward_rounded,
                                color: Colors.white,
                                size: 15,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}