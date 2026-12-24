import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../widgets/common_widgets.dart';
import 'location_picker_screen.dart';
import 'login_screen.dart';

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
  PickedAddress? _picked;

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
      if (d['lat'] is num && d['lng'] is num) {
        setState(() => _picked = PickedAddress(_city.text, _address.text,
            (d['lat'] as num).toDouble(), (d['lng'] as num).toDouble()));
      }
    } catch (_) {
      // leave the form empty if loading fails
    }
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

  Future<void> _saveProfile() async {
    if (!_form.currentState!.validate()) return; // shows the red errors
    final ref = _userRef;
    if (ref == null) return;

    final data = {
      'name': _name.text.trim(),
      'phone': _phone.text.trim(),
      'city': _city.text.trim(),
      'address': _address.text.trim(),
      'lat': _coords?['lat'] ?? FieldValue.delete(),
      'lng': _coords?['lng'] ?? FieldValue.delete(),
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

  // Share ShopEase: opens the phone's share sheet (WhatsApp, Gmail, ...)
  Future<void> _shareApp() async {
    await Share.share('I shop on ShopEase. Try it!');
  }

  // Contact support: opens an email app with the address and subject filled in
  Future<void> _contactSupport() async {
    final uri =
        Uri.parse('mailto:support@shopease.pk?subject=ShopEase%20help');
    try {
      final opened = await launchUrl(uri);
      if (!opened && mounted) showMessage(context, 'No email app found');
    } catch (_) {
      if (mounted) showMessage(context, 'No email app found');
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    goToAndClear(context, const LoginScreen());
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
            const SizedBox(height: 32),
            const Text('Settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.location_on_outlined),
              title: const Text('My location'),
              subtitle: const Text('Pick on map and save'),
              onTap: () async {
                await _pickLocation();
                if (mounted && _picked != null) await _saveProfile();
              },
            ),
            // dark mode switch: ValueListenableBuilder redraws it when the value changes
            ValueListenableBuilder<ThemeMode>(
              valueListenable: ThemeController.mode,
              builder: (context, mode, _) => SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('Dark mode'),
                value: mode == ThemeMode.dark,
                onChanged: ThemeController.setDark,
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.share_outlined),
              title: const Text('Share ShopEase'),
              onTap: _shareApp,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.support_agent_outlined),
              title: const Text('Contact support'),
              onTap: _contactSupport,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.logout_rounded),
              title: const Text('Log out'),
              onTap: _logout,
            ),
          ],
        ),
      ),
    );
  }
}
