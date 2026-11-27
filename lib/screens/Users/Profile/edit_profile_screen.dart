import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/primary_button.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  DocumentReference<Map<String, dynamic>>? _userDocRef;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      setState(() {
        _isLoading = false;
        _error = "You're not signed in.";
      });
      return;
    }

    try {
      // Use the UID directly — the doc ID set at signup — rather than
      // querying by email, which is slower and assumes email uniqueness.
      final docRef = FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .withConverter<Map<String, dynamic>>(
            fromFirestore: (snapshot, _) => snapshot.data() ?? {},
            toFirestore: (value, _) => value,
          );

      final snapshot = await docRef.get();

      if (!mounted) return;

      if (snapshot.exists) {
        final data = snapshot.data() ?? {};
        _nameController.text = data["UserName"] ?? "";
        _phoneController.text = data["Phone"] ?? "";
        _addressController.text = data["Address"] ?? "";
        _userDocRef = docRef;
      } else {
        _error = "Profile not found.";
      }
    } catch (e) {
      if (!mounted) return;
      _error = "Could not load your profile. Please try again.";
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateProfile() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    if (_userDocRef == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Profile reference missing. Try reloading.")),
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await _userDocRef!.update({
        "UserName": _nameController.text.trim(),
        "Phone": _phoneController.text.trim(),
        "Address": _addressController.text.trim(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Profile updated"),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Could not save changes: ${e.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Profile")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    CustomTextField(
                      label: "Full Name",
                      controller: _nameController,
                      icon: Icons.person_outline,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return "Name is required";
                        }
                        if (value.trim().length < 3) {
                          return "Name must be at least 3 characters";
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: "Phone Number",
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      icon: Icons.phone_outlined,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return "Phone number is required";
                        }
                        final regex = RegExp(r'^03[0-9]{9}$');
                        if (!regex.hasMatch(value.trim())) {
                          return "Enter a valid Pakistani phone number";
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: "Address",
                      controller: _addressController,
                      icon: Icons.location_on_outlined,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return "Address is required";
                        }
                        if (value.trim().length < 3) {
                          return "Address must be at least 3 characters";
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 30),
                    PrimaryButton(
                      label: _isSaving ? "Saving..." : "Save Changes",
                      onPressed: _isSaving ? null : _updateProfile,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}