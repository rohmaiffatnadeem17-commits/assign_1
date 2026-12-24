import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/order_notifier.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'location_picker_screen.dart';
import 'product_list_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();
  PickedAddress? _picked;

  final _db = FirebaseFirestore.instance;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _cartDocs = [];
  int _subtotal = 0, _delivery = 0;
  bool _placing = false;

  @override
  void initState() {
    super.initState();
    _loadCart();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    _address.dispose();
    super.dispose();
  }

  // read the cart once
  Future<void> _loadCart() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final snap =
        await _db.collection('carts').doc(uid).collection('items').get();
    int sub = 0;
    for (final d in snap.docs) {
      sub += (d['price'] as num).toInt() * (d['quantity'] as num).toInt();
    }
    if (!mounted) return;
    setState(() {
      _cartDocs = snap.docs;
      _subtotal = sub;
      _delivery = sub >= 5000 ? 0 : 200;
    });
  }

  Future<void> _pickLocation() async {
    final result = await Navigator.push<PickedAddress>(
      context,
      MaterialPageRoute(
          builder: (_) => LocationPickerScreen(initial: _picked)),
    );
    if (result == null || !mounted) return;
    // clear old text if no address was found, so it cannot mismatch the pin
    _city.text = result.city;
    _address.text = result.street;
    setState(() => _picked = result);
  }

  // save coordinates only if the text was not changed after picking
  Map<String, double>? get _coords {
    final p = _picked;
    if (p == null ||
        p.city.trim() != _city.text.trim() ||
        p.street.trim() != _address.text.trim()) {
      return null;
    }
    return {'lat': p.lat, 'lng': p.lng};
  }

  String? _required(String? v, String msg) =>
      (v ?? '').trim().isEmpty ? msg : null;

  Future<void> _placeOrder() async {
    if (!_form.currentState!.validate()) return;
    if (_cartDocs.isEmpty) {
      showMessage(context, 'Your cart is empty');
      return;
    }

    final items = _cartDocs
        .map((d) => {
              'productId': d.id,
              'title': d['title'],
              'price': d['price'],
              'quantity': d['quantity'],
            })
        .toList();

    final order = {
      'userId': FirebaseAuth.instance.currentUser!.uid,
      'items': items,
      'subtotal': _subtotal,
      'deliveryFee': _delivery,
      'total': _subtotal + _delivery,
      'address': {
        'name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'city': _city.text.trim(),
        'street': _address.text.trim(),
        ...?_coords,
      },
      'paymentMethod': 'COD',
      'status': 'placed',
      'createdAt': FieldValue.serverTimestamp(),
    };

    setState(() => _placing = true); // blocks double orders
    try {
      // one batch: save the order AND empty the cart together
      final batch = _db.batch();
      final orderRef = _db.collection('orders').doc();
      batch.set(orderRef, order);
      for (final d in _cartDocs) {
        batch.delete(d.reference);
      }
      await batch.commit();

      OrderNotifier.show(orderRef.id); // NEW: notification
      if (!mounted) return;
      showMessage(context, 'Order placed! ID: ${orderRef.id}');
      goToAndClear(context, const ProductListScreen());
    } catch (e) {
      if (!mounted) return;
      setState(() => _placing = false);
      showMessage(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Checkout'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTextField(
                controller: _name,
                label: 'Full name',
                icon: Icons.person_outline_rounded,
                validator: (v) => _required(v, 'Enter your name'),
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _phone,
                label: 'Phone (03xxxxxxxxx)',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: (v) => RegExp(r'^03\d{9}$').hasMatch((v ?? '').trim())
                    ? null
                    : '11 digits starting with 03',
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                icon: const Icon(Icons.map_outlined),
                label: const Text('Pick location on map'),
                onPressed: _pickLocation,
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _city,
                label: 'City',
                icon: Icons.location_city_outlined,
                validator: (v) => _required(v, 'Enter your city'),
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _address,
                label: 'Street address',
                icon: Icons.home_outlined,
                keyboardType: TextInputType.streetAddress,
                textInputAction: TextInputAction.done,
                validator: (v) => _required(v, 'Enter your address'),
              ),
              const SizedBox(height: 20),
              const Text('Payment: Cash on Delivery',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                '${_cartDocs.length} items · Total: Rs ${_subtotal + _delivery}',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.title(context)),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                  label: 'Place order',
                  loading: _placing,
                  onPressed: _placeOrder),
            ],
          ),
        ),
      ),
    );
  }
}
