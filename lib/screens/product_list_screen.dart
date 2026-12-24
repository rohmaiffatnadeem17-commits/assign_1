import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/order_notifier.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'cart_screen.dart';
import 'home_tab.dart';
import 'login_screen.dart';
import 'profile_tab.dart';

/// Host screen: keeps the header and the bottom bar, and swaps the tab in the middle.
/// (Splash, Login and Checkout still open this screen, so they do not change.)
class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  String _greeting = 'Hi!';
  int _index = 0; // selected tab: 0 = Home, 1 = Profile

  // the two tabs (IndexedStack keeps both alive, so a tab does not reload)
  final List<Widget> _tabs = const [HomeTab(), ProfileTab()];

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      // safety check: not logged in
      WidgetsBinding.instance.addPostFrameCallback((_) => _goToLogin());
      return;
    }
    _loadName(user.uid);
    OrderNotifier.askPermission(); // Android 13+: asks once
  }

  Future<void> _loadName(String uid) async {
    try {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final name = doc.data()?['name'] as String?;
      if (name != null && mounted) setState(() => _greeting = 'Hi, $name');
    } catch (_) {
      // keep the default greeting
    }
  }

  void _goToLogin() {
    if (!mounted) return;
    goToAndClear(context, const LoginScreen());
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    _goToLogin();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // gradient header: greeting + cart + menu
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
                24, MediaQuery.of(context).padding.top + 12, 12, 24),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.navyDark, AppColors.navy],
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: Row(
              children: [
                const LogoBadge(size: 44),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Welcome',
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 13)),
                      Text(
                        _greeting,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Cart',
                  icon: const Icon(Icons.shopping_cart_outlined,
                      color: Colors.white),
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const CartScreen())),
                ),
                PopupMenuButton<String>(
                  iconColor: Colors.white,
                  onSelected: (v) {
                    if (v == 'logout') _logout();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'logout', child: Text('Log out')),
                  ],
                ),
              ],
            ),
          ),

          // the selected tab (Home or Profile)
          Expanded(
            child: IndexedStack(index: _index, children: _tabs),
          ),
        ],
      ),
      // bottom navigation bar: tapping a tab changes _index
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
