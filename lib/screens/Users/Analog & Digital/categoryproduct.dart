import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:watchhub/models/watch.dart';
import 'package:watchhub/screens/Users/Product_Detail/product_detail_screen.dart';

/// Shows all products whose `category` field matches [category]
/// (e.g. "Analog", "Digital"). Reached by tapping the category
/// banner cards on the Home screen.
class CategoryProductsScreen extends StatelessWidget {
  final String category;

  const CategoryProductsScreen({required this.category, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F7F9),
        elevation: 0,
        foregroundColor: Colors.black,
        title: Text(
          '$category Watches',
          style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.black),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('Product')
            .where('category', isEqualTo: category)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Something went wrong: ${snapshot.error}'));
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Text(
                'No $category watches found.',
                style: const TextStyle(color: Colors.black54),
              ),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 0.62,
            ),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              return _CategoryProductCard(productId: doc.id, data: data);
            },
          );
        },
      ),
    );
  }
}

class _CategoryProductCard extends StatelessWidget {
  final String productId;
  final Map<String, dynamic> data;

  const _CategoryProductCard({required this.productId, required this.data});

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;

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
              gallery: data['gallery'] != null ? List<String>.from(data['gallery']) : [],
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
              MaterialPageRoute(builder: (_) => ProductDetailScreen(watch: watch)),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [
                BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
                      child: Builder(
                        builder: (_) {
                          final image = (data['image'] ?? '').toString();

                          if (image.isEmpty) {
                            return Container(
                              height: 150,
                              color: Colors.grey.shade200,
                              child: const Icon(Icons.watch),
                            );
                          }

                          if (image.startsWith('http')) {
                            return Image.network(
                              image,
                              height: 150,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stack) => Container(
                                height: 150,
                                color: Colors.grey.shade200,
                                child: const Icon(Icons.watch),
                              ),
                            );
                          }

                          try {
                            return Image.memory(
                              base64Decode(image),
                              height: 150,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            );
                          } catch (_) {
                            return Container(
                              height: 150,
                              color: Colors.grey.shade200,
                              child: const Icon(Icons.watch),
                            );
                          }
                        },
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.white,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite ? Colors.red : Colors.black,
                            size: 18,
                          ),
                          onPressed: () async {
                            if (userId == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Please login first')),
                              );
                              return;
                            }

                            final wishlistRef = FirebaseFirestore.instance
                                .collection('wishlist')
                                .doc('${userId}_$productId');

                            if (isFavorite) {
                              await wishlistRef.delete();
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
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (data['brand'] ?? '').toString(),
                        style: const TextStyle(
                          color: Color(0xFFC98A00),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (data['name'] ?? '').toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '\$${data['price']}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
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