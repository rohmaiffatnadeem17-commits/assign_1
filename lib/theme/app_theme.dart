import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF172A5A);
  static const navyDark = Color(0xFF0E1B3D);
  static const orange = Color(0xFFF4AB3E);
  static const background = Color(0xFFF5F7FB);
  static const field = Color(0xFFF1F4FA);

  // dark mode colours
  static const darkBackground = Color(0xFF0B1226);
  static const darkCard = Color(0xFF16213F);
  static const darkField = Color(0xFF1F2B4D);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// Background of cards and sheets (white in light mode).
  static Color card(BuildContext context) =>
      isDark(context) ? darkCard : Colors.white;

  /// Colour for titles and strong text (navy in light mode, white in dark mode).
  static Color title(BuildContext context) =>
      isDark(context) ? Colors.white : navy;
}

class AppStrings {
  static const tagline = 'Shop smart, shop easy';
  static const errName = 'Please enter your name';
  static const errEmail = 'Enter a valid email address';
  static const errPassword = 'Password must be at least 6 characters';
  static const errMatch = 'Passwords do not match';
}

class AppTheme {
  static ThemeData get light => _build(
        scheme: ColorScheme.fromSeed(
          seedColor: AppColors.navy,
          primary: AppColors.navy,
          secondary: AppColors.orange,
        ),
        background: AppColors.background,
        field: AppColors.field,
        buttonBg: AppColors.navy,
        buttonFg: Colors.white,
        focus: AppColors.navy,
      );

  static ThemeData get dark => _build(
        scheme: ColorScheme.fromSeed(
          seedColor: AppColors.navy,
          brightness: Brightness.dark,
          primary: AppColors.orange,
          onPrimary: AppColors.navyDark,
          secondary: AppColors.orange,
        ),
        background: AppColors.darkBackground,
        field: AppColors.darkField,
        buttonBg: AppColors.orange,
        buttonFg: AppColors.navyDark,
        focus: AppColors.orange,
      );

  // one builder for both themes, only the colours are different
  static ThemeData _build({
    required ColorScheme scheme,
    required Color background,
    required Color field,
    required Color buttonBg,
    required Color buttonFg,
    required Color focus,
  }) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: c, width: w),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: field,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        border: border(Colors.transparent),
        enabledBorder: border(Colors.transparent),
        focusedBorder: border(focus, 1.6),
        errorBorder: border(Colors.red.shade400),
        focusedErrorBorder: border(Colors.red.shade400, 1.6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: buttonBg,
          foregroundColor: buttonFg,
          minimumSize: const Size.fromHeight(56),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navyDark,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
