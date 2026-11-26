import 'package:cloud_firestore/cloud_firestore.dart';

/// One cart row: carts/{uid}/items/{productId}
class CartItem {
  final String id; // the product id
  final String title, imageUrl;
  final int price, quantity;

  CartItem({
    required this.id,
    required this.title,
    required this.imageUrl,
    required this.price,
    required this.quantity,
  });

  factory CartItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return CartItem(
      id: doc.id,
      title: d['title'] ?? '',
      imageUrl: d['imageUrl'] ?? '',
      price: ((d['price'] ?? 0) as num).toInt(),
      quantity: ((d['quantity'] ?? 1) as num).toInt(),
    );
  }
}
