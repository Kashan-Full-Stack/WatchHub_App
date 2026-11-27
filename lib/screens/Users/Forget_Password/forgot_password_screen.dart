import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/primary_button.dart';

class ForgotPasswordScreen extends StatelessWidget {
  ForgotPasswordScreen({super.key});
  final GlobalKey<FormState> _FKey = GlobalKey<FormState>();
  final TextEditingController ForgetPassword = TextEditingController();

  Future<void> ForgetPassFn(BuildContext context) async {
    var getEmail = ForgetPassword.text.trim();
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: getEmail,
      );
      print("email sent!");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Password reset email sent successfully."),
        ),
      );
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      print("error : $e");

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message ?? "Something went wrong."),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        backgroundColor: AppColors.ivory,
        title: const Text("Reset password"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _FKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Forgot your password?",
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                "Enter your email and we'll send you a link to reset it.",
                style: TextStyle(color: AppColors.slate),
              ),
              const SizedBox(height: 24),
              CustomTextField(
                label: "Email",
                controller: ForgetPassword,
                keyboardType: TextInputType.emailAddress,
                icon: Icons.email_outlined,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Email is required";
                  }

                  final emailRegex =
                      RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');

                  if (!emailRegex.hasMatch(value.trim())) {
                    return "Enter a valid email";
                  }

                  return null;
                },
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: "Send reset link",
                onPressed: () {
                  if (_FKey.currentState!.validate()) {
                    ForgetPassFn(context);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
