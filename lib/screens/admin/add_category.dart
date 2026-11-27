import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:form_field_validator/form_field_validator.dart';
import 'package:watchhub/screens/admin/Read_Category.dart';

class AddCategory extends StatefulWidget {
  const AddCategory({super.key});

  @override
  State<AddCategory> createState() => _AddCategoryState();
}

class _AddCategoryState extends State<AddCategory> {
  // ignore: non_constant_identifier_names
  final GlobalKey<FormState> _FKey = GlobalKey<FormState>();

  final CollectionReference products =
      FirebaseFirestore.instance.collection("Category");

  final TextEditingController category = TextEditingController();

  Future<void> Watch_Category() async {
    if (category.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please Add Category"),
        ),
      );
      return;
    }

    await products.add({
      "category": category.text.trim(),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Category Added Successfully"),
        backgroundColor: Colors.green,
      ),
    );
    category.clear();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ReadCategory(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          leading: IconButton(
              onPressed: () {
                Navigator.pop(context);
              },
              icon: const Icon(Icons.arrow_back)),
          title: const Text("Watch Category"),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: IconButton(
                iconSize: 32, // icon size
                icon: const Icon(
                  Icons.visibility,
                  color: Colors.black,
                ),
                tooltip: "View Categories",
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ReadCategory(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        body: Container(
          width: double.infinity,
          height: double.infinity,
          margin: EdgeInsets.only(left: 16, right: 16),
          child: Form(
            key: _FKey, //
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: category,
                    autovalidateMode: AutovalidateMode.onUnfocus,
                    validator: MultiValidator([
                      RequiredValidator(errorText: "Category is required"),
                    ]).call,
                    decoration: const InputDecoration(
                      labelText: "Category",
                      prefixIcon: Icon(Icons.category),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  
                  const SizedBox(height: 15),
                  ElevatedButton(
                    onPressed: () {
                      Watch_Category();
                    },
                    child: const Text("Add Category"),
                  )
                ],
              ),
            ),
          ),
        ));
  }
}
