import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/product.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'cart_screen.dart';
import 'login_screen.dart';
import 'product_detail_screen.dart';

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  String _greeting = 'Hi!';
  late Future<List<Product>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadProducts();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      // safety check: not logged in
      WidgetsBinding.instance.addPostFrameCallback((_) => _goToLogin());
      return;
    }
    _loadName(user.uid);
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

  // read all products from Firestore
  Future<List<Product>> _loadProducts() async {
    final snap = await FirebaseFirestore.instance.collection('products').get();
    return snap.docs.map(Product.fromDoc).toList();
  }

  void _retry() => setState(() => _future = _loadProducts());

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

          // product grid
          Expanded(
            child: FutureBuilder<List<Product>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: _retry,
                      child:
                          const Text('Could not load products. Tap to retry.'),
                    ),
                  );
                }
                final products = snap.data ?? [];
                if (products.isEmpty) {
                  return const Center(child: Text('No products yet.'));
                }
                return GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, // 2 columns
                    childAspectRatio: 0.74,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, i) =>
                      _ProductCard(product: products[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => ProductDetailScreen(productId: product.id)),
      ),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.navy.withOpacity(0.08),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProductImage(url: product.imageUrl, height: 130),
            const SizedBox(height: 8),
            Text(product.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text('Rs ${product.price}',
                style: const TextStyle(
                    color: Color(0xFFE08A00), fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
