import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
// import '../../providers/cart_provider.dart';
import '../../../theme/app_theme.dart';
import 'home_screen.dart';
import '../Search/search_screen.dart';
import '../Wishlist/wishlist_screen.dart';
import '../Cart/cart_screen.dart';
import '../Profile/profile_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  final String? _uid = FirebaseAuth.instance.currentUser?.uid;

  Stream<QuerySnapshot>? _wishlistCountStreamCache;
  Stream<QuerySnapshot> get _wishlistCountStream {
    return _wishlistCountStreamCache ??= FirebaseFirestore.instance
        .collection("wishlist")
        .where("userId", isEqualTo: _uid)
        .snapshots();
  }

  Stream<QuerySnapshot>? _cartCountStreamCache;
  Stream<QuerySnapshot> get _cartCountStream {
    return _cartCountStreamCache ??= FirebaseFirestore.instance
        .collection("cart")
        .where("userId", isEqualTo: _uid)
        .snapshots();
  }

  final List<Widget> _tabs = [
    HomeScreen(),
    SearchScreen(),
    WishlistScreen(),
    CartScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    // final cartCount = context.watch<CartProvider>().itemCount;

    return Scaffold(
      body: IndexedStack(index: _index, children: _tabs),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              // ignore: deprecated_member_use
              color: Colors.black.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavIcon(
                  icon: Icons.home_filled,
                  label: 'Home',
                  selected: _index == 0,
                  onTap: () => setState(() => _index = 0),
                ),
                _NavIcon(
                  icon: Icons.search_rounded,
                  label: 'Search',
                  selected: _index == 1,
                  onTap: () => setState(() => _index = 1),
                ),
                StreamBuilder<QuerySnapshot>(
                  stream: _wishlistCountStream,
                  builder: (context, snapshot) {
                    final count =
                        snapshot.hasData ? snapshot.data!.docs.length : 0;
                    return _NavIcon(
                      icon: Icons.favorite_rounded,
                      label: 'Wishlist',
                      selected: _index == 2,
                      onTap: () => setState(() => _index = 2),
                      badgeCount: count,
                    );
                  },
                ),
                StreamBuilder<QuerySnapshot>(
                  stream: _cartCountStream,
                  builder: (context, snapshot) {
                    final count =
                        snapshot.hasData ? snapshot.data!.docs.length : 0;
                    return _NavIcon(
                      icon: Icons.shopping_bag_rounded,
                      label: 'Cart',
                      selected: _index == 3,
                      onTap: () => setState(() => _index = 3),
                      badgeCount: count,
                    );
                  },
                ),
                _NavIcon(
                  icon: Icons.person_rounded,
                  label: 'Profile',
                  selected: _index == 4,
                  onTap: () => setState(() => _index = 4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  const _NavIcon({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.ink : AppColors.slate;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, color: color, size: 24),
              if (badgeCount > 0)
                Positioned(
                  right: -8,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: AppColors.gold,
                      shape: BoxShape.circle,
                    ),
                    constraints:
                        const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      '$badgeCount',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
          if (selected)
            Container(
              margin: const EdgeInsets.only(top: 3),
              height: 3,
              width: 14,
              decoration: BoxDecoration(
                color: AppColors.gold,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}