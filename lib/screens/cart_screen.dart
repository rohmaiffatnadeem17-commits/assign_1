import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/cart_item.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'checkout_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final cartRef = FirebaseFirestore.instance
        .collection('carts')
        .doc(uid)
        .collection('items');

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('My Cart'),
      ),
      // StreamBuilder = live updates: runs again every time the cart changes
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: cartRef.snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Could not load cart'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!.docs.map(CartItem.fromDoc).toList();

          int subtotal = 0;
          for (final c in items) {
            subtotal += c.price * c.quantity;
          }
          // Rs 200 delivery, free from Rs 5,000
          final delivery = (subtotal == 0 || subtotal >= 5000) ? 0 : 200;

          return Column(
            children: [
              Expanded(
                child: items.isEmpty
                    ? const Center(child: Text('Your cart is empty'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: items.length,
                        itemBuilder: (context, i) {
                          final c = items[i];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.card(context),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 64,
                                  height: 64,
                                  child: ProductImage(
                                      url: c.imageUrl, height: 64, radius: 12),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(c.title,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                      Text('Rs ${c.price * c.quantity}',
                                          style: const TextStyle(
                                              color: Color(0xFFE08A00),
                                              fontWeight: FontWeight.w700)),
                                      GestureDetector(
                                        onTap: () => cartRef.doc(c.id).delete(),
                                        child: Padding(
                                          padding: const EdgeInsets.only(top: 4),
                                          child: Text('Remove',
                                              style: TextStyle(
                                                  color:
                                                      AppColors.title(context))),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton.outlined(
                                  icon: const Icon(Icons.remove),
                                  onPressed: () {
                                    if (c.quantity > 1) {
                                      cartRef
                                          .doc(c.id)
                                          .update({'quantity': c.quantity - 1});
                                    }
                                  },
                                ),
                                SizedBox(
                                  width: 28,
                                  child: Text('${c.quantity}',
                                      textAlign: TextAlign.center),
                                ),
                                IconButton.outlined(
                                  icon: const Icon(Icons.add),
                                  onPressed: () => cartRef
                                      .doc(c.id)
                                      .update({'quantity': c.quantity + 1}),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Subtotal: Rs $subtotal'),
                      Text(delivery == 0
                          ? 'Delivery: Free'
                          : 'Delivery: Rs $delivery'),
                      Text('Total: Rs ${subtotal + delivery}',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.title(context))),
                      const SizedBox(height: 12),
                      PrimaryButton(
                        label: 'Checkout',
                        loading: false,
                        onPressed: () {
                          if (subtotal == 0) {
                            showMessage(context, 'Your cart is empty');
                          } else {
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const CheckoutScreen()));
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
