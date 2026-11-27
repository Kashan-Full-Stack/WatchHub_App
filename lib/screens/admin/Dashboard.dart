import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:watchhub/login_screen.dart';
import 'package:watchhub/screens/admin/Read_Category.dart';
import 'package:watchhub/screens/admin/Read_Product.dart';
import 'package:watchhub/screens/admin/add_category.dart';
import 'package:watchhub/screens/admin/contact.dart';
import 'package:watchhub/screens/admin/orders.dart';
import 'package:watchhub/screens/admin/reviews.dart';
import 'add_product.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Cached once so StreamBuilders below don't resubscribe on every
  // rebuild (e.g. when the drawer opens/closes).
  Stream<QuerySnapshot>? _productsStreamCache;
  Stream<QuerySnapshot> get _productsStream => _productsStreamCache ??=
      FirebaseFirestore.instance.collection("Product").snapshots();

  Stream<QuerySnapshot>? _usersStreamCache;
  Stream<QuerySnapshot> get _usersStream => _usersStreamCache ??=
      FirebaseFirestore.instance.collection("users").snapshots();

  Stream<QuerySnapshot>? _ordersStreamCache;
  Stream<QuerySnapshot> get _ordersStream => _ordersStreamCache ??=
      FirebaseFirestore.instance.collection("orders").snapshots();

  Stream<QuerySnapshot>? _categoryStreamCache;
  Stream<QuerySnapshot> get _categoryStream => _categoryStreamCache ??=
      FirebaseFirestore.instance.collection("Category").snapshots();

  Stream<QuerySnapshot>? _contactStreamCache;
  Stream<QuerySnapshot> get _contactStream => _contactStreamCache ??=
      FirebaseFirestore.instance.collection("Contact").snapshots();

  Stream<QuerySnapshot>? _reviewsStreamCache;
  Stream<QuerySnapshot> get _reviewsStream => _reviewsStreamCache ??=
      FirebaseFirestore.instance.collection("Reviews").snapshots();

  Widget dashboardCard(
    IconData icon,
    String title,
    String value,
    Color color,
  ) {
    return Container(
      width: 170,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            blurRadius: 8,
            color: Colors.grey.shade300,
            offset: const Offset(0, 3),
          )
        ],
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: color.withOpacity(.15),
            child: Icon(
              icon,
              color: color,
              size: 30,
            ),
          ),
          SizedBox(height: 15),
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 5),
          Text(
            title,
            style: TextStyle(
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  // Wraps dashboardCard in a StreamBuilder + tap handler, showing "…"
  // while the first snapshot is loading. `compute` turns the docs into
  // the display string (a count, a formatted total, etc). `onTap`
  // navigates to the relevant management screen.
  Widget liveDashboardCard({
    required Stream<QuerySnapshot> stream,
    required IconData icon,
    required String title,
    required Color color,
    required String Function(List<QueryDocumentSnapshot> docs) compute,
    VoidCallback? onTap,
  }) {
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        final value = snapshot.hasData ? compute(snapshot.data!.docs) : "…";
        return InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: dashboardCard(icon, title, value, color),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(
                color: Colors.black,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 35,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.watch,
                      size: 40,
                      color: Colors.black,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    "Admin Portal",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.add_box),
              title: const Text("Add Product"),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AddProduct(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.inventory_2),
              title: const Text("View Products"),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ReadProduct(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add),
              title: const Text("Add Category"),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddCategory(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.category),
              title: const Text("View Categories"),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ReadCategory(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long),
              title: const Text("Manage orders"),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminOrdersScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.star_rate),
              title: const Text("Requsted Reviews"),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminReviewsScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.mail_outline),
              title: const Text("Requsted Contact"),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AdminContactsScreen(),
                  ),
                );
              },
            ),
            Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text("Logout"),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LoginScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(
            Icons.menu,
            color: Colors.black,
          ),
          onPressed: () {
            _scaffoldKey.currentState!.openDrawer();
          },
        ),
        title: Text(
          "Admin Portal",
          style: TextStyle(
            color: Colors.grey,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            const Center(
              child: Text(
                "Welcome Admin",
                style: TextStyle(
                  fontSize: 34,
                  color: Colors.grey,
                ),
              ),
            ),
            SizedBox(height: 40),
            Wrap(
              spacing: 15,
              runSpacing: 15,
              children: [
                SizedBox(
                  width: (MediaQuery.of(context).size.width - 55) / 2,
                  child: liveDashboardCard(
                    stream: _productsStream,
                    icon: Icons.shopping_bag,
                    title: "Products",
                    color: Colors.blue,
                    compute: (docs) => "${docs.length}",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ReadProduct(),
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(
                  width: (MediaQuery.of(context).size.width - 55) / 2,
                  child: liveDashboardCard(
                    stream: _usersStream,
                    icon: Icons.people,
                    title: "Users",
                    color: Colors.green,
                    compute: (docs) => "${docs.length}",
                    // No dedicated "manage users" screen exists yet in
                    // this project. Point this to that screen once you
                    // add one, e.g.:
                    // onTap: () => Navigator.push(context,
                    //   MaterialPageRoute(builder: (_) => const ManageUsersScreen())),
                    onTap: null,
                  ),
                ),
                SizedBox(
                  width: (MediaQuery.of(context).size.width - 55) / 2,
                  child: liveDashboardCard(
                    stream: _ordersStream,
                    icon: Icons.inventory_2,
                    title: "Orders",
                    color: Colors.orange,
                    compute: (docs) => "${docs.length}",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AdminOrdersScreen(),
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(
                  width: (MediaQuery.of(context).size.width - 55) / 2,
                  child: liveDashboardCard(
                    stream: _contactStream,
                    icon: Icons.mail,
                    title: "Contact Messages",
                    color: Colors.teal,
                    compute: (docs) => "${docs.length}",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AdminContactsScreen(),
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(
                  width: (MediaQuery.of(context).size.width - 55) / 2,
                  child: liveDashboardCard(
                    stream: _categoryStream,
                    icon: Icons.category,
                    title: "Category",
                    color: Colors.indigo,
                    compute: (docs) => "${docs.length}",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ReadCategory(),
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(
                  width: (MediaQuery.of(context).size.width - 55) / 2,
                  child: liveDashboardCard(
                    stream: _reviewsStream,
                    icon: Icons.star,
                    title: "Reviews",
                    color: Colors.amber,
                    compute: (docs) => "${docs.length}",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AdminReviewsScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            SizedBox(height: 40),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: const [
                  Icon(
                    Icons.watch,
                    size: 70,
                    color: Colors.black,
                  ),
                  SizedBox(height: 15),
                  Text(
                    "WatchHub Admin Dashboard",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    "Manage Products, Users and Orders from one place.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}