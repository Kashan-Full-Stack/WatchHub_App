import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:form_field_validator/form_field_validator.dart';
import 'package:watchhub/screens/Users/Home/home_shell.dart';
import 'package:watchhub/screens/admin/Dashboard.dart';
import 'theme/app_theme.dart';
import 'widgets/primary_button.dart';
import 'screens/Users/Forget_Password/forgot_password_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _FKey = GlobalKey<FormState>();
  final CollectionReference users =
      FirebaseFirestore.instance.collection("users");
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _loading = false;
  String? _error;
  bool _obscurePassword = true;

  // Set after a failed login attempt so the exact field(s) at fault show
  // their own inline error below them (email, password, or both).
  // Cleared as soon as the user edits that field again.
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ignore: non_constant_identifier_names
  Future<void> SignIn() async {
    if (!_FKey.currentState!.validate()) {
      return;
    }

    final getEmail = _emailController.text.trim();
    final getPassword = _passwordController.text.trim();

    setState(() {
      _loading = true;
      _error = null;
      _emailError = null;
      _passwordError = null;
    });

    try {
      UserCredential userCredential =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: getEmail,
        password: getPassword,
      );
      User? getUser = userCredential.user;
      QuerySnapshot querySnapshot =
          await users.where("Email", isEqualTo: getEmail).get();
      if (querySnapshot.docs.isEmpty) {
        setState(() {
          _loading = false;
          _error = "No User Found";
        });
        return;
      }
      Map<String, dynamic> userData =
          querySnapshot.docs.first.data() as Map<String, dynamic>;
      String role = userData["Role"] ?? "User";

      setState(() {
        _loading = false;
      });

      if (getUser != null) {
        if (role == "Admin") {
          Navigator.pushReplacement(
            // ignore: use_build_context_synchronously
            context,
            MaterialPageRoute(
              builder: (_) => const AdminHome(),
            ),
          );
        } else {
          Navigator.pushReplacement(
            // ignore: use_build_context_synchronously
            context,
            MaterialPageRoute(
              builder: (_) => const HomeShell(),
            ),
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      // Map the Firebase error code to the specific field(s) it belongs
      // to, so the message shows right under the email and/or password
      // input instead of as one generic banner.
      String? emailErr;
      String? passwordErr;

      switch (e.code) {
        case 'invalid-email':
        case 'user-not-found':
          emailErr = 'Incorrect email';
          break;
        case 'wrong-password':
          passwordErr = 'Incorrect password';
          break;
        case 'invalid-credential':
        case 'invalid-login-credentials':
          // Newer Firebase Auth versions return this single generic code
          // for both a wrong email and a wrong password, since it no
          // longer tells them apart — so show it under both fields.
          emailErr = 'Incorrect email';
          passwordErr = 'Incorrect password';
          break;
        default:
          break;
      }

      setState(() {
        _loading = false;
        _emailError = emailErr;
        _passwordError = passwordErr;
        // Only fall back to the generic banner for errors that aren't
        // about the email/password fields themselves (e.g. too-many-
        // requests, network-request-failed).
        _error = (emailErr == null && passwordErr == null) ? e.message : null;
      });
      // Force the fields to re-run their validators now so the new
      // inline errors actually render immediately.
      _FKey.currentState?.validate();
    } catch (e) {
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> signInWithGoogle() async {
    try {
      GoogleAuthProvider googleProvider = GoogleAuthProvider();

      UserCredential userCredential =
          await FirebaseAuth.instance.signInWithPopup(googleProvider);

      if (userCredential.user != null) {
        Navigator.pushReplacement(
          // ignore: use_build_context_synchronously
          context,
          MaterialPageRoute(
            builder: (_) => const HomeShell(),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      print(e.message);
    }
  }

  // Lets someone browse the app without signing in. FirebaseAuth stays
  // signed out — screens like Wishlist/Cart/Order History already check
  // `FirebaseAuth.instance.currentUser == null` and show "Please login
  // first", so those stay gated automatically without any extra work
  // here. This just skips straight to HomeShell for browsing.
  void _continueAsGuest() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: Form(
          key: _FKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 30),
                Icon(Icons.watch, color: AppColors.gold, size: 40),
                const SizedBox(height: 18),
                Text('Welcome back',
                    style: Theme.of(context).textTheme.displaySmall),
                const SizedBox(height: 6),
                Text(
                  'Sign in to continue exploring WatchHub.',
                  style: TextStyle(color: AppColors.slate),
                ),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _emailController,
                  autovalidateMode: AutovalidateMode.onUnfocus, //
                  onChanged: (_) {
                    // Clear the server-side error as soon as the user
                    // starts fixing the email — otherwise it would keep
                    // showing "Incorrect email" even after a correction.
                    if (_emailError != null) {
                      setState(() => _emailError = null);
                    }
                  },
                  validator: (value) {
                    // A login failure takes priority over the plain
                    // format checks, since the format can be valid while
                    // still being the wrong email.
                    if (_emailError != null) return _emailError;
                    return MultiValidator([
                      RequiredValidator(errorText: "Email is required"),
                      EmailValidator(errorText: "Email should be valid")
                    ]).call(value);
                  },
                  decoration: const InputDecoration(
                      border: OutlineInputBorder(
                          borderSide: BorderSide(color: Colors.green)),
                      label: Text("Email"),
                      prefixIcon: Icon(Icons.email_outlined)
                      // hint: Text("Email")
                      ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  autovalidateMode: AutovalidateMode.onUnfocus, //
                  obscureText: _obscurePassword,
                  onChanged: (_) {
                    if (_passwordError != null) {
                      setState(() => _passwordError = null);
                    }
                  },
                  validator: (value) {
                    if (_passwordError != null) return _passwordError;
                    return MultiValidator([
                      RequiredValidator(errorText: "Password is required"),
                      MinLengthValidator(6,
                          errorText: "Password must be at least 6 characters"),
                    ]).call(value);
                  },
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.green),
                    ),
                    labelText: "Password",
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ForgotPasswordScreen()),
                    ),
                    child: const Text('Forgot password?'),
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(_error!,
                        style: TextStyle(color: AppColors.danger)),
                  ),
                const SizedBox(height: 8),
                PrimaryButton(
                  label: 'Log in',
                  onPressed: SignIn,
                  loading: _loading,
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    const Expanded(child: Divider(thickness: 1)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        "Or continue with",
                        style: TextStyle(
                          color: AppColors.slate,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const Expanded(child: Divider(thickness: 1)),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: () async {
                      await signInWithGoogle();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 252, 253, 255),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: Row(
                      mainAxisSize:
                          MainAxisSize.min, // Row sirf content jitni hogi
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SvgPicture.asset(
                          'assets/images/google-color.svg',
                          width: 24,
                          height: 24,
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          "Google",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton(
                    onPressed: _continueAsGuest,
                    child: Text(
                      'Continue without account',
                      style: TextStyle(
                        color: AppColors.slate,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SignupScreen()),
                    ),
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(
                          color: AppColors.slate,
                          fontSize: 13,
                        ),
                        children: [
                          const TextSpan(
                            text: "Don't have an account? ",
                          ),
                          TextSpan(
                            text: "Sign up",
                            style: TextStyle(
                              color: AppColors.gold,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}