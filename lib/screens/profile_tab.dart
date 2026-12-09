import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Profile tab: shows the email and lets the user edit name, phone, city, address.
/// Data lives in the same Firestore document as sign-up: users/{uid}.
class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();

  DocumentReference<Map<String, dynamic>>? _userRef; // users/{uid}
  String _email = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return; // the host screen sends the user to Login
    _email = user.email ?? '';
    _userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
    _loadProfile();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    _address.dispose();
    super.dispose();
  }

  // fill the form with the saved values
  Future<void> _loadProfile() async {
    try {
      final doc = await _userRef!.get();
      if (!mounted) return; // the screen was closed while waiting
      final d = doc.data() ?? {};
      _name.text = d['name'] ?? '';
      _phone.text = d['phone'] ?? '';
      _city.text = d['city'] ?? '';
      _address.text = d['address'] ?? '';
    } catch (_) {
      // leave the form empty if loading fails
    }
  }

  String? _required(String? v, String msg) =>
      (v ?? '').trim().isEmpty ? msg : null;

  Future<void> _saveProfile() async {
    if (!_form.currentState!.validate()) return; // shows the red errors
    final ref = _userRef;
    if (ref == null) return;

    final data = {
      'name': _name.text.trim(),
      'phone': _phone.text.trim(),
      'city': _city.text.trim(),
      'address': _address.text.trim(),
    };

    setState(() => _saving = true);
    try {
      // merge: true keeps email and createdAt from sign-up
      // (without it, set() would replace the whole document)
      await ref.set(data, SetOptions(merge: true));
      if (!mounted) return;
      showMessage(context, 'Profile saved');
    } catch (_) {
      if (!mounted) return;
      showMessage(context, 'Could not save, try again');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // avatar with the first letter of the email + the email itself
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: AppColors.orange,
                    child: Text(
                      _email.isEmpty ? '?' : _email[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(_email, style: const TextStyle(fontSize: 16)),
                ],
              ),
            ),
            const SizedBox(height: 24),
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
            AppTextField(
              controller: _city,
              label: 'City',
              icon: Icons.location_city_outlined,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _address,
              label: 'Street address',
              icon: Icons.home_outlined,
              keyboardType: TextInputType.streetAddress,
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Save profile',
              loading: _saving,
              onPressed: _saveProfile,
            ),
            // Step 4 adds the settings section here
          ],
        ),
      ),
    );
  }
}
