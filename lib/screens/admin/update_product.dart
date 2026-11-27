import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:form_field_validator/form_field_validator.dart';
import 'package:image_picker/image_picker.dart';

import 'Read_Product.dart';

class UpdateProduct extends StatefulWidget {
  final String productId;
  final Map<String, dynamic> productData;

  const UpdateProduct({
    super.key,
    required this.productId,
    required this.productData,
  });

  @override
  State<UpdateProduct> createState() => _UpdateProductState();
}

class _UpdateProductState extends State<UpdateProduct> {
  // ---------------------------------------------------------------------
  // Image constraints — keep these in sync with AddProduct
  // ---------------------------------------------------------------------
  static const int maxImageSizeInBytes = 1 * 1024 * 1024; // 1 MB
  static const int maxImageWidth = 1080;
  static const int maxImageHeight = 1080;

  String? selectedCategory;

  final CollectionReference categoryCollection =
      FirebaseFirestore.instance.collection("Category");

  Uint8List? selectedImage;
  String? base64Image;
  bool isLoading = false;

  final ImagePicker picker = ImagePicker();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final CollectionReference products =
      FirebaseFirestore.instance.collection("Product");

  final TextEditingController productName = TextEditingController();
  final TextEditingController brand = TextEditingController();
  final TextEditingController price = TextEditingController();
  final TextEditingController description = TextEditingController();
  final TextEditingController stock = TextEditingController();

  @override
  void initState() {
    super.initState();

    productName.text = widget.productData["name"] ?? "";
    brand.text = widget.productData["brand"] ?? "";
    price.text = widget.productData["price"].toString();
    description.text = widget.productData["description"] ?? "";
    stock.text = widget.productData["stock"].toString();

    selectedCategory = widget.productData["category"];

    if (widget.productData["image"] != null &&
        widget.productData["image"].toString().isNotEmpty) {
      try {
        base64Image = widget.productData["image"];
        selectedImage = base64Decode(base64Image!);
      } catch (_) {
        // Corrupt/invalid stored image — just leave it empty so the
        // user can pick a fresh one instead of crashing the screen.
        base64Image = null;
        selectedImage = null;
      }
    }
  }

  @override
  void dispose() {
    productName.dispose();
    brand.dispose();
    price.dispose();
    description.dispose();
    stock.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------

  void _showMessage(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  Future<Size> _getImageDimensions(Uint8List bytes) async {
    final ui.Codec codec = await ui.instantiateImageCodec(bytes);
    final ui.FrameInfo frame = await codec.getNextFrame();
    final size = Size(
      frame.image.width.toDouble(),
      frame.image.height.toDouble(),
    );
    frame.image.dispose();
    return size;
  }

  Future<void> pickImage() async {
    try {
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      final Uint8List bytes = await image.readAsBytes();

      // ---- 1) File size validation ----
      if (bytes.lengthInBytes > maxImageSizeInBytes) {
        final sizeInMb =
            (bytes.lengthInBytes / (1024 * 1024)).toStringAsFixed(2);
        _showMessage(
          "Image too large ($sizeInMb MB). Please pick an image under "
          "${(maxImageSizeInBytes / (1024 * 1024)).toStringAsFixed(0)} MB.",
        );
        return;
      }

      // ---- 2) Resolution / dimension validation ----
      late final Size dimensions;
      try {
        dimensions = await _getImageDimensions(bytes);
      } catch (_) {
        _showMessage("Selected file is not a valid image.");
        return;
      }

      if (dimensions.width > maxImageWidth ||
          dimensions.height > maxImageHeight) {
        _showMessage(
          "Image resolution too high (${dimensions.width.toInt()}x"
          "${dimensions.height.toInt()}). Max allowed is "
          "${maxImageWidth}x$maxImageHeight.",
        );
        return;
      }

      setState(() {
        selectedImage = bytes;
        base64Image = base64Encode(bytes);
      });
    } catch (e) {
      _showMessage("Could not load image: $e");
    }
  }

  Future<void> updateProduct() async {
    if (selectedCategory == null) {
      _showMessage("Please Select Category");
      return;
    }
    if (selectedImage == null || base64Image == null) {
      _showMessage("Please Select Product Image");
      return;
    }

    setState(() => isLoading = true);

    try {
      await products.doc(widget.productId).update({
        "name": productName.text.trim(),
        "brand": brand.text.trim(),
        "category": selectedCategory,
        "price": double.parse(price.text.trim()),
        "description": description.text.trim(),
        "stock": int.parse(stock.text.trim()),
        "image": base64Image,
      });

      if (!mounted) return;
      _showMessage("Product Updated Successfully", isError: false);

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ReadProduct()),
      );
    } on FirebaseException catch (e) {
      // e.g. Firestore's 1 MB document limit, permissions, offline, etc.
      _showMessage("Failed to update product: ${e.message ?? e.code}");
    } catch (e) {
      _showMessage("Something went wrong: $e");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text("Update Product"),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: IconButton(
              iconSize: 32,
              icon: const Icon(Icons.visibility, color: Colors.black),
              tooltip: "View Products",
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const ReadProduct()),
                );
              },
            ),
          ),
        ],
      ),
      body: Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              // stretch = every child (inputs, dropdown, button) takes
              // the full available width — same as AddProduct.
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 15),

                // ---------------- Product Name ----------------
                TextFormField(
                  controller: productName,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z ]')),
                    LengthLimitingTextInputFormatter(40),
                  ],
                  validator: MultiValidator([
                    RequiredValidator(errorText: "Product Name is required"),
                    MinLengthValidator(3,
                        errorText: "Name must be at least 3 characters"),
                  ]).call,
                  decoration: const InputDecoration(
                    labelText: "Product Name",
                    prefixIcon: Icon(Icons.watch),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 15),

                // ---------------- Brand ----------------
                TextFormField(
                  controller: brand,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z ]')),
                    LengthLimitingTextInputFormatter(30),
                  ],
                  validator: MultiValidator([
                    RequiredValidator(errorText: "Brand is required"),
                    MinLengthValidator(2,
                        errorText: "Brand must be at least 2 characters"),
                  ]).call,
                  decoration: const InputDecoration(
                    labelText: "Brand",
                    prefixIcon: Icon(Icons.business),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 15),

                // ---------------- Category ----------------
                StreamBuilder<QuerySnapshot>(
                  stream: categoryCollection.snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Text("No Category Found");
                    }

                    final categoryItems = snapshot.data!.docs.map((doc) {
                      return DropdownMenuItem<String>(
                        value: doc["category"],
                        child: Text(doc["category"]),
                      );
                    }).toList();

                    return DropdownButtonFormField<String>(
                      value: categoryItems
                              .any((item) => item.value == selectedCategory)
                          ? selectedCategory
                          : null,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: "Category",
                        prefixIcon: Icon(Icons.category),
                        border: OutlineInputBorder(),
                      ),
                      items: categoryItems,
                      onChanged: (value) =>
                          setState(() => selectedCategory = value),
                      validator: (value) =>
                          value == null ? "Please Select Category" : null,
                    );
                  },
                ),
                const SizedBox(height: 15),

                // ---------------- Price ----------------
                TextFormField(
                  controller: price,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  inputFormatters: [
                    // Only digits and a single decimal point, max 2 decimal places
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,2}')),
                  ],
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Price is required";
                    }
                    final parsed = double.tryParse(value.trim());
                    if (parsed == null) {
                      return "Enter a valid price";
                    }
                    if (parsed <= 0) {
                      return "Price must be greater than 0";
                    }
                    return null;
                  },
                  decoration: const InputDecoration(
                    labelText: "Price",
                    prefixIcon: Icon(Icons.attach_money),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 15),

                // ---------------- Description ----------------
                TextFormField(
                  controller: description,
                  maxLines: 3,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  inputFormatters: [LengthLimitingTextInputFormatter(300)],
                  validator: MultiValidator([
                    RequiredValidator(errorText: "Description is required"),
                    MinLengthValidator(10, errorText: "Minimum 10 characters"),
                  ]).call,
                  decoration: const InputDecoration(
                    labelText: "Description",
                    prefixIcon: Icon(Icons.description),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 15),

                // ---------------- Stock ----------------
                TextFormField(
                  controller: stock,
                  keyboardType: TextInputType.number,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Stock is required";
                    }
                    final parsed = int.tryParse(value.trim());
                    if (parsed == null) {
                      return "Numbers only";
                    }
                    if (parsed < 0) {
                      return "Stock cannot be negative";
                    }
                    return null;
                  },
                  decoration: const InputDecoration(
                    labelText: "Stock",
                    prefixIcon: Icon(Icons.inventory),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 15),

                // ---------------- Product Image ----------------
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Product Image",
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: isLoading ? null : pickImage,
                      child: Container(
                        height: 180,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(
                              color: Colors.grey.shade400, width: 1.5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: selectedImage == null
                            ? const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo,
                                      size: 55, color: Colors.grey),
                                  SizedBox(height: 10),
                                  Text(
                                    "Tap to Select Image",
                                    style: TextStyle(
                                        fontSize: 16, color: Colors.grey),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    "Max 1 MB · Max 1080x1080",
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.grey),
                                  ),
                                ],
                              )
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(selectedImage!,
                                    fit: BoxFit.cover),
                              ),
                      ),
                    ),
                    if (selectedImage == null)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          "Please select product image",
                          style: TextStyle(color: Colors.red, fontSize: 12),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),

                // Note: removed the duplicate "Update Product" TextButton
                // that used to sit here doing nothing (onPressed: () {}).
                // "View Products" now lives in the AppBar actions instead.

                ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () async {
                          if (_formKey.currentState!.validate()) {
                            await updateProduct();
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text("Update Product"),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// import 'dart:convert';
// import 'dart:typed_data';

// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter/material.dart';
// import 'package:form_field_validator/form_field_validator.dart';
// import 'package:image_picker/image_picker.dart';

// import 'Read_Product.dart';

// class UpdateProduct extends StatefulWidget {
//   final String productId;
//   final Map<String, dynamic> productData;

//   const UpdateProduct({
//     super.key,
//     required this.productId,
//     required this.productData,
//   });

//   @override
//   State<UpdateProduct> createState() => _UpdateProductState();
// }

// class _UpdateProductState extends State<UpdateProduct> {
//   String? selectedCategory;

//   final CollectionReference categoryCollection =
//       FirebaseFirestore.instance.collection("Category");

//   Uint8List? selectedImage;
//   String? base64Image;

//   final ImagePicker picker = ImagePicker();

//   final GlobalKey<FormState> _FKey = GlobalKey<FormState>();

//   final CollectionReference products =
//       FirebaseFirestore.instance.collection("Product");

//   final TextEditingController productName = TextEditingController();
//   final TextEditingController brand = TextEditingController();
//   final TextEditingController price = TextEditingController();
//   final TextEditingController description = TextEditingController();
//   final TextEditingController stock = TextEditingController();

//   @override
//   void initState() {
//     super.initState();

//     productName.text = widget.productData["name"] ?? "";
//     brand.text = widget.productData["brand"] ?? "";
//     price.text = widget.productData["price"].toString();
//     description.text = widget.productData["description"] ?? "";
//     stock.text = widget.productData["stock"].toString();

//     selectedCategory = widget.productData["category"];

//     if (widget.productData["image"] != null &&
//         widget.productData["image"].toString().isNotEmpty) {
//       base64Image = widget.productData["image"];
//       selectedImage = base64Decode(base64Image!);
//     }
//   }

//   Future<void> pickImage() async {
//     final XFile? image = await picker.pickImage(
//       source: ImageSource.gallery,
//     );

//     if (image != null) {
//       Uint8List bytes = await image.readAsBytes();

//       setState(() {
//         selectedImage = bytes;
//         base64Image = base64Encode(bytes);
//       });
//     }
//   }

//   Future<void> updateProduct() async {
//     if (selectedCategory == null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text("Please Select Category"),
//         ),
//       );
//       return;
//     }

//     await products.doc(widget.productId).update({
//       "name": productName.text.trim(),
//       "brand": brand.text.trim(),
//       "category": selectedCategory,
//       "price": double.parse(price.text.trim()),
//       "description": description.text.trim(),
//       "stock": int.parse(stock.text.trim()),
//       "image": base64Image,
//     });

//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(
//         content: Text("Product Updated Successfully"),
//         backgroundColor: Colors.green,
//       ),
//     );

//     Navigator.pushReplacement(
//       context,
//       MaterialPageRoute(
//         builder: (_) => const ReadProduct(),
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         leading: IconButton(
//           onPressed: () {
//             Navigator.pop(context);
//           },
//           icon: const Icon(Icons.arrow_back),
//         ),
//         title: const Text("Update Product"),
//       ),
//       body: Container(
//         width: double.infinity,
//         height: double.infinity,
//         margin: const EdgeInsets.symmetric(horizontal: 16),
//         child: Form(
//           key: _FKey,
//           child: SingleChildScrollView(
//             child: Column(
//               children: [
//                 const SizedBox(height: 15),
//                 TextFormField(
//                   controller: productName,
//                   autovalidateMode: AutovalidateMode.onUnfocus,
//                   validator: MultiValidator([
//                     RequiredValidator(errorText: "Product Name is required"),
//                     PatternValidator(
//                       r'^[A-Za-z ]{3,}$',
//                       errorText: "Minimum 3 letters",
//                     ),
//                   ]).call,
//                   decoration: const InputDecoration(
//                     labelText: "Product Name",
//                     prefixIcon: Icon(Icons.watch),
//                     border: OutlineInputBorder(),
//                   ),
//                 ),
//                 const SizedBox(height: 15),
//                 TextFormField(
//                   controller: brand,
//                   autovalidateMode: AutovalidateMode.onUnfocus,
//                   validator: MultiValidator([
//                     RequiredValidator(errorText: "Brand is required"),
//                     PatternValidator(
//                       r'^[A-Za-z ]{2,}$',
//                       errorText: "Invalid Brand",
//                     ),
//                   ]).call,
//                   decoration: const InputDecoration(
//                     labelText: "Brand",
//                     prefixIcon: Icon(Icons.business),
//                     border: OutlineInputBorder(),
//                   ),
//                 ),
//                 const SizedBox(height: 15),
//                 StreamBuilder<QuerySnapshot>(
//                   stream: categoryCollection.snapshots(),
//                   builder: (context, snapshot) {
//                     if (snapshot.connectionState == ConnectionState.waiting) {
//                       return const CircularProgressIndicator();
//                     }

//                     if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
//                       return const Text("No Category Found");
//                     }

//                     List<DropdownMenuItem<String>> categoryItems =
//                         snapshot.data!.docs.map((doc) {
//                       return DropdownMenuItem<String>(
//                         value: doc["category"],
//                         child: Text(doc["category"]),
//                       );
//                     }).toList();

//                     return DropdownButtonFormField<String>(
//                       value: categoryItems
//                               .any((item) => item.value == selectedCategory)
//                           ? selectedCategory
//                           : null,
//                       decoration: const InputDecoration(
//                         labelText: "Category",
//                         prefixIcon: Icon(Icons.category),
//                         border: OutlineInputBorder(),
//                       ),
//                       items: categoryItems,
//                       onChanged: (value) {
//                         setState(() {
//                           selectedCategory = value;
//                         });
//                       },
//                       validator: (value) {
//                         if (value == null) {
//                           return "Please Select Category";
//                         }
//                         return null;
//                       },
//                     );
//                   },
//                 ),
//                 const SizedBox(height: 15),
//                 TextFormField(
//                   controller: price,
//                   keyboardType: TextInputType.number,
//                   autovalidateMode: AutovalidateMode.onUnfocus,
//                   validator: MultiValidator([
//                     RequiredValidator(errorText: "Price is required"),
//                     PatternValidator(
//                       r'^[0-9]+(\.[0-9]{1,2})?$',
//                       errorText: "Enter valid price",
//                     ),
//                   ]).call,
//                   decoration: const InputDecoration(
//                     labelText: "Price",
//                     prefixIcon: Icon(Icons.attach_money),
//                     border: OutlineInputBorder(),
//                   ),
//                 ),
//                 const SizedBox(height: 15),
//                 TextFormField(
//                   controller: description,
//                   maxLines: 3,
//                   autovalidateMode: AutovalidateMode.onUnfocus,
//                   validator: MultiValidator([
//                     RequiredValidator(errorText: "Description is required"),
//                     MinLengthValidator(
//                       10,
//                       errorText: "Minimum 10 characters",
//                     ),
//                   ]).call,
//                   decoration: const InputDecoration(
//                     labelText: "Description",
//                     prefixIcon: Icon(Icons.description),
//                     border: OutlineInputBorder(),
//                   ),
//                 ),
//                 const SizedBox(height: 15),
//                 TextFormField(
//                   controller: stock,
//                   keyboardType: TextInputType.number,
//                   autovalidateMode: AutovalidateMode.onUnfocus,
//                   validator: MultiValidator([
//                     RequiredValidator(errorText: "Stock is required"),
//                     PatternValidator(
//                       r'^[0-9]+$',
//                       errorText: "Numbers only",
//                     ),
//                   ]).call,
//                   decoration: const InputDecoration(
//                     labelText: "Stock",
//                     prefixIcon: Icon(Icons.inventory),
//                     border: OutlineInputBorder(),
//                   ),
//                 ),
//                 const SizedBox(height: 15),
//                 Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     const Text(
//                       "Product Image",
//                       style: TextStyle(
//                         fontSize: 16,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                     const SizedBox(height: 10),
//                     GestureDetector(
//                       onTap: () async {
//                         await pickImage();
//                       },
//                       child: Container(
//                         height: 180,
//                         width: double.infinity,
//                         decoration: BoxDecoration(
//                           color: Colors.white,
//                           border: Border.all(
//                             color: Colors.grey.shade400,
//                             width: 1.5,
//                           ),
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                         child: selectedImage == null
//                             ? const Column(
//                                 mainAxisAlignment: MainAxisAlignment.center,
//                                 children: [
//                                   Icon(
//                                     Icons.add_a_photo,
//                                     size: 55,
//                                     color: Colors.grey,
//                                   ),
//                                   SizedBox(height: 10),
//                                   Text(
//                                     "Tap to Select Image",
//                                     style: TextStyle(
//                                       fontSize: 16,
//                                       color: Colors.grey,
//                                     ),
//                                   ),
//                                 ],
//                               )
//                             : ClipRRect(
//                                 borderRadius: BorderRadius.circular(12),
//                                 child: Image.memory(
//                                   selectedImage!,
//                                   fit: BoxFit.cover,
//                                 ),
//                               ),
//                       ),
//                     ),
//                     if (selectedImage == null)
//                       const Padding(
//                         padding: EdgeInsets.only(top: 6),
//                         child: Text(
//                           "Please select product image",
//                           style: TextStyle(
//                             color: Colors.red,
//                             fontSize: 12,
//                           ),
//                         ),
//                       ),
//                   ],
//                 ),
//                 const SizedBox(height: 20),
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceAround,
//                   children: [
//                     TextButton(
//                       onPressed: () {},
//                       child: const Text("Update Product"),
//                     ),
//                     TextButton(
//                       onPressed: () {
//                         Navigator.pushReplacement(
//                           context,
//                           MaterialPageRoute(
//                             builder: (_) => const ReadProduct(),
//                           ),
//                         );
//                       },
//                       child: const Text("View Products"),
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 20),
//                 ElevatedButton(
//                   onPressed: () async {
//                     if (_FKey.currentState!.validate()) {
//                       await updateProduct();
//                     }
//                   },
//                   child: const Text("Update Product"),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   @override
//   void dispose() {
//     productName.dispose();
//     brand.dispose();
//     price.dispose();
//     description.dispose();
//     stock.dispose();
//     // search?.dispose();
//     super.dispose();
//   }
// }
