import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/product.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId; // the list sends only the id
  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  Product? _product;
  int _qty = 1;
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    _loadProduct();
  }

  Future<void> _loadProduct() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('products')
          .doc(widget.productId)
          .get();
      if (!doc.exists) throw Exception('missing');
      if (mounted) setState(() => _product = Product.fromDoc(doc));
    } catch (_) {
      if (!mounted) return;
      showMessage(context, 'Could not load product');
      Navigator.pop(context);
    }
  }

  Future<void> _addToCart() async {
    final p = _product;
    if (p == null) return;
    final uid = FirebaseAuth.instance.currentUser!.uid;
    setState(() => _adding = true);
    try {
      await FirebaseFirestore.instance
          .collection('carts')
          .doc(uid)
          .collection('items')
          .doc(p.id) // same product = same document
          .set({
        'title': p.title,
        'price': p.price,
        'imageUrl': p.imageUrl,
        'quantity': FieldValue.increment(_qty), // adds to the old quantity
      }, SetOptions(merge: true));
      if (mounted) showMessage(context, 'Added to cart');
    } catch (e) {
      if (mounted) showMessage(context, e.toString());
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _product;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: Text(p?.title ?? 'Product'),
      ),
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProductImage(url: p.imageUrl, height: 260, radius: 20),
                  const SizedBox(height: 16),
                  Text(p.title,
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.title(context))),
                  const SizedBox(height: 4),
                  Text('Rs ${p.price}',
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFE08A00))),
                  const SizedBox(height: 4),
                  Text(
                    p.stock < 5
                        ? 'Only ${p.stock} left · ${p.category}'
                        : p.category,
                    style: TextStyle(color: Colors.grey.shade500),
                  ),
                  const SizedBox(height: 12),
                  Text(p.description, style: const TextStyle(height: 1.4)),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      IconButton.outlined(
                        icon: const Icon(Icons.remove),
                        onPressed: () {
                          if (_qty > 1) setState(() => _qty--); // min 1
                        },
                      ),
                      SizedBox(
                        width: 52,
                        child: Text('$_qty',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700)),
                      ),
                      IconButton.outlined(
                        icon: const Icon(Icons.add),
                        onPressed: () {
                          if (_qty < p.stock) setState(() => _qty++); // max stock
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  PrimaryButton(
                      label: 'Add to cart',
                      loading: _adding,
                      onPressed: _addToCart),
                ],
              ),
            ),
    );
  }
}
