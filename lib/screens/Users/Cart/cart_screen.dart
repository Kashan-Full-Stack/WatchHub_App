import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:watchhub/models/watch.dart';
import 'package:watchhub/screens/Users/Product_Detail/product_detail_screen.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/empty_state.dart';
import '../Checkout/checkout_screen.dart';

class CartScreen extends StatelessWidget {
  CartScreen({super.key});

  // Fetches the product's current stock and only increments the cart
  // quantity if it's still below that stock. Shows a snackbar instead
  // of incrementing when the limit is reached.
  Future<void> _incrementQuantity(
    BuildContext context, {
    required User user,
    required String productId,
    required int currentQuantity,
  }) async {
    try {
      final productDoc = await FirebaseFirestore.instance
          .collection('Product')
          .doc(productId)
          .get();

      final stock = (productDoc.data()?['stock'] as num?)?.toInt() ?? 0;

      if (currentQuantity >= stock) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Only $stock in stock — you already have the max in your cart'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      await FirebaseFirestore.instance
          .collection('cart')
          .doc('${user.uid}_$productId')
          .update({
        'quantity': FieldValue.increment(1),
      });
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update quantity: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen to auth state directly instead of caching
    // FirebaseAuth.instance.currentUser in a field. If this screen is
    // kept alive by a parent (e.g. an IndexedStack-based bottom nav) and
    // never rebuilt, a cached field would freeze at whatever the user
    // was when the widget was first created — showing "Please login
    // first" forever even after a later successful login. This
    // StreamBuilder re-evaluates on every sign-in/sign-out.
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      initialData: FirebaseAuth.instance.currentUser,
      builder: (context, authSnapshot) {
        final user = authSnapshot.data;

        if (user == null) {
          return const Scaffold(
            body: Center(
              child: Text("Please login first"),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text("Your Cart"),
          ),
          body: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection("cart")
                .where("userId", isEqualTo: user.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return EmptyState(
                  icon: Icons.shopping_bag_outlined,
                  title: "Your cart is empty",
                  message: "Browse the collection and add a piece you love.",
                );
              }

              final docs = snapshot.data!.docs;

              double total = 0;

              for (var doc in docs) {
                final data = doc.data() as Map<String, dynamic>;

                total += (data["price"] ?? 0).toDouble() *
                    (data["quantity"] ?? 0);
              }

              return Column(
                children: [
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                      itemCount: docs.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final data =
                            docs[index].data() as Map<String, dynamic>;

                        final productId = data["productId"];
                        final quantity = data["quantity"];
                        final price = (data["price"] ?? 0).toDouble();

                        return GestureDetector(
                          onTap: () async {
                            final productDoc = await FirebaseFirestore
                                .instance
                                .collection("Product")
                                .doc(productId)
                                .get();

                            if (!productDoc.exists) return;

                            final product = productDoc.data()!;

                            final watch = Watch(
                              id: productDoc.id,
                              name: product["name"] ?? "",
                              brand: product["brand"] ?? "",
                              type: product["type"] ?? "",
                              price:
                                  (product["price"] as num?)?.toDouble() ?? 0,
                              imageUrl: product["image"] ?? "",
                              gallery: product["gallery"] != null
                                  ? List<String>.from(product["gallery"])
                                  : [],
                              description: product["description"] ?? "",
                              specifications: product["specifications"] !=
                                      null
                                  ? Map<String, String>.from(
                                      product["specifications"])
                                  : {},
                              stock: product["stock"] ?? 0,
                              rating: (product["rating"] as num?)
                                      ?.toDouble() ??
                                  4.5,
                              reviewCount: product["reviewCount"] ?? 0,
                              isFeatured: product["isFeatured"] ?? false,
                            );

                            if (!context.mounted) return;
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ProductDetailScreen(watch: watch),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Builder(
                                    builder: (context) {
                                      final image = data["imageUrl"] ?? "";

                                      if (image.isEmpty) {
                                        return Container(
                                          width: 70,
                                          height: 70,
                                          color: AppColors.charcoalLight,
                                          child: Icon(
                                            Icons.watch,
                                            color: AppColors.gold,
                                          ),
                                        );
                                      }

                                      if (image
                                          .toString()
                                          .startsWith("http")) {
                                        return Image.network(
                                          image,
                                          width: 70,
                                          height: 70,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                            return Container(
                                              width: 70,
                                              height: 70,
                                              color: AppColors.charcoalLight,
                                              child: Icon(
                                                Icons.watch,
                                                color: AppColors.gold,
                                              ),
                                            );
                                          },
                                        );
                                      }

                                      return Image.memory(
                                        base64Decode(image),
                                        width: 70,
                                        height: 70,
                                        fit: BoxFit.cover,
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        data["name"],
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        "\$${price.toStringAsFixed(0)}",
                                        style: TextStyle(
                                          color: AppColors.slate,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          _qtyButton(
                                            Icons.remove,
                                            () async {
                                              if (quantity <= 1) {
                                                await FirebaseFirestore
                                                    .instance
                                                    .collection("cart")
                                                    .doc(
                                                        "${user.uid}_$productId")
                                                    .delete();
                                              } else {
                                                await FirebaseFirestore
                                                    .instance
                                                    .collection("cart")
                                                    .doc(
                                                        "${user.uid}_$productId")
                                                    .update({
                                                  "quantity":
                                                      FieldValue.increment(
                                                          -1),
                                                });
                                              }
                                            },
                                          ),
                                          Padding(
                                            padding:
                                                const EdgeInsets.symmetric(
                                                    horizontal: 12),
                                            child: Text(
                                              "$quantity",
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          _qtyButton(
                                            Icons.add,
                                            () => _incrementQuantity(
                                              context,
                                              user: user,
                                              productId: productId,
                                              currentQuantity:
                                                  (quantity as num).toInt(),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () async {
                                    await FirebaseFirestore.instance
                                        .collection("cart")
                                        .doc("${user.uid}_$productId")
                                        .delete();
                                  },
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: AppColors.danger,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 26),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 12,
                          offset: const Offset(0, -3),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Total",
                              style: TextStyle(
                                color: AppColors.slate,
                              ),
                            ),
                            Text(
                              "\$${total.toStringAsFixed(2)}",
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CheckoutScreen(),
                                ),
                              );
                            },
                            child: const Text(
                              "Proceed to checkout",
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _qtyButton(
    IconData icon,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          border: Border.all(
            color: AppColors.slate.withOpacity(0.3),
          ),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(
          icon,
          size: 14,
        ),
      ),
    );
  }
}