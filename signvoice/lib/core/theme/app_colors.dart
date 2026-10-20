import 'package:flutter/material.dart';

/// Brand colour tokens for SignVoice.
///
/// Widgets should read colours from [Theme.of(context).colorScheme] where a
/// matching role exists, and use these tokens only for brand-specific
/// surfaces (such as the dark hero card) that have no Material role.
abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFF0E7490);
  static const Color primaryDark = Color(0xFF0B4F61);
  static const Color primaryContainer = Color(0xFFDDF1F5);
  static const Color ink = Color(0xFF082F3A);

  // Supporting
  static const Color success = Color(0xFF059669);
  static const Color successContainer = Color(0xFFD9F2E8);
  static const Color live = Color(0xFFDC2626);
  static const Color amber = Color(0xFFB45309);
  static const Color amberContainer = Color(0xFFFCEBD5);

  // Neutrals
  static const Color background = Color(0xFFF3F6F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color outline = Color(0xFFDCE4E7);
  static const Color textPrimary = Color(0xFF0B1F26);
  static const Color textSecondary = Color(0xFF4A5E66);
  static const Color textMuted = Color(0xFF6B7C83);
  static const Color onDark = Color(0xFFFFFFFF);
  static const Color onDarkMuted = Color(0xFFB9D3DA);
}
