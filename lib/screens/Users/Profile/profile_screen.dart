import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../theme/app_theme.dart';
import '../../../login_screen.dart';
import '../FAQs/faq_screen.dart';
import '../Support/support_screen.dart';
import 'edit_profile_screen.dart';
import '../Order_history/order_history_screen.dart';

class ProfileScreen extends StatefulWidget {
  ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    User? firebaseUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: Text('Profile')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          StreamBuilder<QuerySnapshot>(
            stream: firebaseUser == null
                ? null
                : FirebaseFirestore.instance
                    .collection("users")
                    .where("Email", isEqualTo: firebaseUser.email)
                    .snapshots(),
            builder: (context, snapshot) {
              String name = "Guest";
              String email = "";

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                final data =
                    snapshot.data!.docs.first.data() as Map<String, dynamic>;

                name = data["UserName"] ?? "Guest";
                email = data["Email"] ?? "";
              }

              return Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: AppColors.heroGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: AppColors.gold,
                      child: Text(
                        name[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: Colors.indigo,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            email,
                            style: TextStyle(
                              color: AppColors.slate,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (firebaseUser != null)
                      IconButton(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const EditProfileScreen(),
                            ),
                          );
                        },
                        icon: Icon(
                          Icons.edit_outlined,
                          color: AppColors.goldSoft,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          SizedBox(height: 20),
          _menuTile(
            context,
            icon: Icons.receipt_long_outlined,
            label: 'Order History',
            onTap: () {
              // Guest -> LoginScreen instead of Order History, since
              // order history is tied to a logged-in account.
              if (FirebaseAuth.instance.currentUser == null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
                return;
              }

              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => OrderHistoryScreen()),
              );
            },
          ),
          _menuTile(
            context,
            icon: Icons.support_agent_outlined,
            label: 'Customer Support',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => SupportScreen()),
            ),
          ),
          _menuTile(
            context,
            icon: Icons.help_outline,
            label: 'FAQs',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => FaqScreen()),
            ),
          ),
          SizedBox(height: 10),

          // Guest sees "Login" (takes them to LoginScreen). Logged-in
          // user sees "Log out" as before, signing out and returning to
          // LoginScreen.
          if (firebaseUser == null)
            _menuTile(
              context,
              icon: Icons.login_rounded,
              label: 'Login',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              },
            )
          else
            _menuTile(
              context,
              icon: Icons.logout_rounded,
              label: 'Log out',
              danger: true,
              onTap: () async {
                await FirebaseAuth.instance.signOut();
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _menuTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: danger ? AppColors.danger : AppColors.ink),
                SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: danger ? AppColors.danger : AppColors.ink,
                    ),
                  ),
                ),
                if (!danger) Icon(Icons.chevron_right, color: AppColors.slate),
              ],
            ),
          ),
        ),
      ),
    );
  }
}