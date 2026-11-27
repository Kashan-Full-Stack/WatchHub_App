import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:form_field_validator/form_field_validator.dart';
import 'package:watchhub/login_screen.dart';
import 'package:watchhub/screens/Users/Home/home_shell.dart';
import 'theme/app_theme.dart';
import 'widgets/custom_text_field.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final CollectionReference users =
      FirebaseFirestore.instance.collection('users');

  final GlobalKey<FormState> _fKey = GlobalKey<FormState>();

  final TextEditingController username = TextEditingController();
  final TextEditingController email = TextEditingController();
  final TextEditingController address = TextEditingController();
  final TextEditingController password = TextEditingController();
  final TextEditingController confirmPassword = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    username.dispose();
    email.dispose();
    address.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  Future<void> signUpFn() async {
    final inputUsername = username.text.trim();
    final inputEmail = email.text.trim();
    final inputAddress = address.text.trim();
    final inputPassword = password.text.trim();
    final inputConfirmPassword = confirmPassword.text.trim();

    final isValid = _fKey.currentState?.validate() ?? false;
    if (!isValid) return;

    if (inputPassword != inputConfirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Passwords do not match"),
          duration: Duration(seconds: 2),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // Create the auth account first — this is the source of truth
      // for the UID, not FirebaseAuth.instance.currentUser (which is
      // stale/null before this call completes).
      final credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: inputEmail,
        password: inputPassword,
      );

      final uid = credential.user?.uid;
      if (uid == null) {
        throw FirebaseAuthException(
          code: 'no-uid',
          message: 'Could not retrieve the new user ID.',
        );
      }

      // Never store the raw password — Firebase Auth already hashes
      // and manages it securely on its own.
      await users.doc(uid).set({
        'UserName': inputUsername,
        'Email': inputEmail,
        'Address': inputAddress,
        'Role': "User",
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Account Created"),
          duration: Duration(seconds: 2),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message ?? "Signup failed. Please try again."),
          duration: const Duration(seconds: 3),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Something went wrong. Please try again."),
          duration: Duration(seconds: 3),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> signInWithGoogle() async {
    try {
      GoogleAuthProvider googleProvider = GoogleAuthProvider();

      UserCredential userCredential =
          await FirebaseAuth.instance.signInWithPopup(googleProvider);

      if (userCredential.user != null) {
        Navigator.pushReplacement(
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(backgroundColor: AppColors.ivory),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Form(
          key: _fKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Create your account',
                  style: Theme.of(context).textTheme.displaySmall),
              const SizedBox(height: 6),
              Text(
                'Join WatchHub.',
                style: TextStyle(color: AppColors.slate),
              ),
              const SizedBox(height: 28),
              CustomTextField(
                label: 'User name',
                controller: username,
                icon: Icons.person_outline,
                validator: MultiValidator([
                  RequiredValidator(errorText: "Username is required"),
                  MinLengthValidator(
                    3,
                    errorText: "Username must be at least 3 characters",
                  ),
                  MaxLengthValidator(
                    20,
                    errorText: "Username must not exceed 20 characters",
                  ),
                  PatternValidator(
                    r'^[a-zA-Z ]+$',
                    errorText: "Username can contain only letters",
                  ),
                ]).call,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Email',
                controller: email,
                keyboardType: TextInputType.emailAddress,
                icon: Icons.email_outlined,
                validator: MultiValidator(
                  [
                    RequiredValidator(errorText: "Email is required"),
                    EmailValidator(errorText: "Email should be valid"),
                  ],
                ).call,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Address',
                controller: address,
                icon: Icons.location_on_outlined,
                validator: MultiValidator(
                  [
                    RequiredValidator(errorText: "Address is required"),
                    MinLengthValidator(3,
                        errorText: "Address must be at least 3 characters"),
                    MaxLengthValidator(100,
                        errorText: "Address must not exceed 100 characters"),
                  ],
                ).call,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Password',
                controller: password,
                obscure: _obscurePassword,
                icon: Icons.lock_outline,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
                validator: MultiValidator(
                  [
                    RequiredValidator(errorText: "Password is required"),
                    MinLengthValidator(
                      6,
                      errorText: "Password must be at least 6 characters",
                    ),
                  ],
                ).call,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                label: 'Confirm Password',
                controller: confirmPassword,
                obscure: _obscureConfirmPassword,
                icon: Icons.lock_outline,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureConfirmPassword
                        ? Icons.visibility_off
                        : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscureConfirmPassword = !_obscureConfirmPassword;
                    });
                  },
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return "Confirm Password is required";
                  }
                  if (value != password.text) {
                    return "Passwords do not match";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 50),
              Center(
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : signUpFn,
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(Colors.white),
                            ),
                          )
                        : const Text(
                            "Sign Up",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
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
              const SizedBox(height: 20),
              Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                    );
                  },
                  child: RichText(
                    text: TextSpan(
                      style: TextStyle(
                        color: AppColors.slate,
                        fontSize: 14,
                      ),
                      children: [
                        const TextSpan(
                          text: "Already have an Account? ",
                        ),
                        TextSpan(
                          text: "Sign In",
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
    );
  }
}

// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:form_field_validator/form_field_validator.dart';
// import 'package:watchhub/login_screen.dart';
// import 'theme/app_theme.dart';
// import 'widgets/custom_text_field.dart';

// class SignupScreen extends StatefulWidget {
//   const SignupScreen({super.key});

//   @override
//   State<SignupScreen> createState() => _SignupScreenState();
// }

// class _SignupScreenState extends State<SignupScreen> {
//   final CollectionReference users =
//       FirebaseFirestore.instance.collection('users');

//   GlobalKey<FormState> _fKey = GlobalKey<FormState>();

//   TextEditingController username = TextEditingController();
//   TextEditingController email = TextEditingController();
//   TextEditingController password = TextEditingController();
//   TextEditingController confirmPassword = TextEditingController();

//   User? currentUser = FirebaseAuth.instance.currentUser;
//   bool _obscurePassword = true;
//   bool _obscureConfirmPassword = true;

//   Future<void> signUpFn() async {
//     var InputUsername = username.text.trim();
//     var InputEmail = email.text.trim();
//     var InputPassword = password.text.trim();
//     var InputConfirmPassword = confirmPassword.text.trim();

//     final validation = _fKey.currentState?.validate();

//     if (validation == true) {
//       if (InputPassword == InputConfirmPassword) {
//         await FirebaseAuth.instance
//             .createUserWithEmailAndPassword(
//               email: InputEmail,
//               password: InputPassword,
//             )
//             .then(
//               (value) => {
//                 print("User Created"),
//                 users.doc(currentUser!.uid).set({
//                   'UserName': InputUsername,
//                   'Email': InputEmail,
//                   'Password': InputPassword,
//                   'Role': "User",
//                 }),
//                 print("User Added"),
//               },
//             );

//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text("Account Created"),
//             duration: Duration(seconds: 2),
//             backgroundColor: Colors.green,
//           ),
//         );

//         Navigator.pop(context);
//       } else {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text("Passwords do not match"),
//             duration: Duration(seconds: 2),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: AppColors.ivory,
//       appBar: AppBar(backgroundColor: AppColors.ivory),
//       body: SingleChildScrollView(
//         padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
//         child: Form(
//           key: _fKey,
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text('Create your account',
//                   style: Theme.of(context).textTheme.displaySmall),
//               const SizedBox(height: 6),
//               Text(
//                 'Join WatchHub.',
//                 style: TextStyle(color: AppColors.slate),
//               ),
//               const SizedBox(height: 28),
//               CustomTextField(
//                 label: 'user name',
//                 controller: username,
//                 icon: Icons.person_outline,
//                 validator: MultiValidator(
//                   [
//                     RequiredValidator(errorText: "Username is required"),
//                     MinLengthValidator(3,
//                         errorText: "Username must be at least 3 characters"),
//                     MaxLengthValidator(20,
//                         errorText: "Username must not exceed 20 characters"),
//                   ],
//                 ).call,
//               ),
//               const SizedBox(height: 16),
//               CustomTextField(
//                 label: 'Email',
//                 controller: email,
//                 keyboardType: TextInputType.emailAddress,
//                 icon: Icons.email_outlined,
//                 validator: MultiValidator(
//                   [
//                     RequiredValidator(errorText: "Email is required"),
//                     EmailValidator(errorText: "Email should be valid"),
//                   ],
//                 ).call,
//               ),
//               const SizedBox(height: 16),
//               CustomTextField(
//                 label: 'Password',
//                 controller: password,
//                 obscure: _obscurePassword,
//                 icon: Icons.lock_outline,
//                 suffixIcon: IconButton(
//                   icon: Icon(
//                     _obscurePassword ? Icons.visibility_off : Icons.visibility,
//                   ),
//                   onPressed: () {
//                     setState(() {
//                       _obscurePassword = !_obscurePassword;
//                     });
//                   },
//                 ),
//                 validator: MultiValidator(
//                   [
//                     RequiredValidator(errorText: "Password is required"),
//                     MinLengthValidator(
//                       6,
//                       errorText: "Password must be at least 6 characters",
//                     ),
//                   ],
//                 ).call,
//               ),
//               const SizedBox(height: 16),
//               CustomTextField(
//                 label: 'Confirm Password',
//                 controller: confirmPassword,
//                 obscure: _obscureConfirmPassword,
//                 icon: Icons.lock_outline,
//                 suffixIcon: IconButton(
//                   icon: Icon(
//                     _obscureConfirmPassword
//                         ? Icons.visibility_off
//                         : Icons.visibility,
//                   ),
//                   onPressed: () {
//                     setState(() {
//                       _obscureConfirmPassword = !_obscureConfirmPassword;
//                     });
//                   },
//                 ),
//                 validator: (value) {
//                   if (value == null || value.isEmpty) {
//                     return "Confirm Password is required";
//                   }
//                   if (value != password.text) {
//                     return "Passwords do not match";
//                   }
//                   return null;
//                 },
//               ),
//               const SizedBox(height: 50),
//               Center(
//                 child: SizedBox(
//                   width: double.infinity,
//                   height: 50,
//                   child: ElevatedButton(
//                     onPressed: signUpFn,
//                     child: const Text(
//                       "Sign Up",
//                       style: TextStyle(
//                         color: Colors.white,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//               const SizedBox(height: 10),
//               Center(
//                 child: TextButton(
//                   onPressed: () {
//                     Navigator.pushReplacement(
//                       context,
//                       MaterialPageRoute(
//                         builder: (context) => const LoginScreen(),
//                       ),
//                     );
//                   },
//                   child: RichText(
//                     text: TextSpan(
//                       style: TextStyle(
//                         color: AppColors.slate,
//                         fontSize: 14,
//                       ),
//                       children: [
//                         const TextSpan(
//                           text: "Already have an Account? ",
//                         ),
//                         TextSpan(
//                           text: "Sign In",
//                           style: TextStyle(
//                             color: AppColors.gold,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
