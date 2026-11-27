import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:form_field_validator/form_field_validator.dart';
import 'Read_Category.dart';

class UpdateCategory extends StatefulWidget {
  final String categoryId;
  final Map<String, dynamic> categoryData;

  const UpdateCategory({
    super.key,
    required this.categoryId,
    required this.categoryData,
  });

  @override
  State<UpdateCategory> createState() => _UpdateCategoryState();
}

class _UpdateCategoryState extends State<UpdateCategory> {
  final GlobalKey<FormState> _FKey = GlobalKey<FormState>();

  final CollectionReference categoryCollection =
      FirebaseFirestore.instance.collection("Category");

  final TextEditingController category = TextEditingController();

  @override
  void initState() {
    super.initState();
    category.text = widget.categoryData["category"] ?? "";
  }

  Future<void> updateCategory() async {
    await categoryCollection.doc(widget.categoryId).update({
      "category": category.text.trim(),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Category Updated Successfully"),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const ReadCategory(),
      ),
    );
  }

  @override
  void dispose() {
    category.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Update Category"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _FKey,
          child: Column(
            children: [
              TextFormField(
                controller: category,
                validator: MultiValidator([
                  RequiredValidator(errorText: "Category is required"),
                ]).call,
                decoration: const InputDecoration(
                  labelText: "Category",
                  prefixIcon: Icon(Icons.category),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  if (_FKey.currentState!.validate()) {
                    await updateCategory();
                  }
                },
                child: const Text("Update Category"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
