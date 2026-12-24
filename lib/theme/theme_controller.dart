import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the dark mode choice with SharedPreferences
/// (a small notebook of key-value settings that stays after the app closes).
class ThemeController {
  static const _key = 'dark_mode';

  /// MaterialApp listens to this value; when it changes, the whole app rebuilds.
  static final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.light);

  /// Call once before runApp(): read the saved choice.
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final dark = prefs.getBool(_key) ?? false;
    mode.value = dark ? ThemeMode.dark : ThemeMode.light;
  }

  /// Switch the theme now and save the choice.
  static Future<void> setDark(bool on) async {
    mode.value = on ? ThemeMode.dark : ThemeMode.light;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, on);
  }
}
