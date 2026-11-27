// Read_Product.dart
// NOTE: Starter template. Replace UpdateProduct import if needed.

import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:watchhub/screens/admin/update_product.dart';
import 'add_product.dart';

class ReadProduct extends StatefulWidget {
  const ReadProduct({super.key});

  @override
  State<ReadProduct> createState() => _ReadProductState();
}

class _ReadProductState extends State<ReadProduct> {
  final products = FirebaseFirestore.instance.collection("Product");
  final search = TextEditingController();
  String query = "";

  Future<void> deleteProduct(String id) async {
    await products.doc(id).delete();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Product deleted")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Products")),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => AddProduct()),
          );
        },
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: "Search...",
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => query = v.toLowerCase()),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: products.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("No Products"));
                }

                final docs = snapshot.data!.docs.where((d) {
                  final data = d.data() as Map<String, dynamic>;
                  return (data["name"] ?? "")
                      .toString()
                      .toLowerCase()
                      .contains(query);
                }).toList();

                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final doc = docs[i];
                    final data = doc.data() as Map<String, dynamic>;

                    return Card(
                      margin: const EdgeInsets.all(10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: data["image"] != null &&
                                      data["image"].toString().isNotEmpty
                                  ? Image.memory(
                                      base64Decode(data["image"]),
                                      width: 90,
                                      height: 90,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      width: 90,
                                      height: 90,
                                      color: Colors.grey.shade300,
                                      child: const Icon(Icons.image),
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(data["name"] ?? "",
                                      style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold)),
                                  Text("Brand: ${data["brand"]}"),
                                  Text("Category: ${data["category"]}"),
                                  Text("Price: ${data["price"]}"),
                                  Text("Stock: ${data["stock"]}"),
                                  const SizedBox(height: 6),
                                  Text(
                                    data["description"] ?? "",
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (v) {
                                if (v == "delete") {
                                  deleteProduct(doc.id);
                                } else if (v == "update") {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => UpdateProduct(
                                        productId: doc.id,
                                        productData: data,
                                      ),
                                    ),
                                  );
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: "update",
                                  child: Text("Update"),
                                ),
                                PopupMenuItem(
                                  value: "delete",
                                  child: Text("Delete"),
                                ),
                              ],
                            )
                            // PopupMenuButton<String>(
                            //   onSelected: (v) {
                            //     if (v == "delete") {
                            //       deleteProduct(doc.id);
                            //     } else {
                            //       ScaffoldMessenger.of(context).showSnackBar(
                            //         const SnackBar(
                            //           content: Text(
                            //               "Connect your UpdateProduct page here."),
                            //         ),
                            //       );
                            //     }
                            //   },
                            //   itemBuilder: (_) => const [
                            //     PopupMenuItem(
                            //         value: "update", child: Text("Update")),
                            //     PopupMenuItem(
                            //         value: "delete", child: Text("Delete")),
                            //   ],
                            // )
                          ],
                        ),
                      ),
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
