import 'package:cloud_firestore/cloud_firestore.dart';

/// One product document from Firestore: products/{id}
class Product {
  final String id;
  final String title, description, category, imageUrl;
  final int price, stock;

  Product({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.imageUrl,
    required this.price,
    required this.stock,
  });

  factory Product.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Product(
      id: doc.id,
      title: d['title'] ?? '',
      description: d['description'] ?? '',
      category: d['category'] ?? '',
      imageUrl: d['imageUrl'] ?? '',
      price: ((d['price'] ?? 0) as num).toInt(),
      stock: ((d['stock'] ?? 0) as num).toInt(),
    );
  }
}
