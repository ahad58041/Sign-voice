import 'package:flutter/material.dart';

/// Brand colour tokens for SignVoice.
///
/// The palette is taken from the launcher icon (deep teal ground, mint hand,
/// warm off-white ear), so the app and its icon read as one brand.
///
/// Widgets read colours from `Theme.of(context).colorScheme` where a matching
/// role exists, and use these tokens only for brand surfaces (such as the
/// dark header) that have no Material role. Raw hex values live only here.
abstract final class AppColors {
  // Brand
  /// Interactive teal: buttons, links, selected states. 5.4:1 on white.
  static const Color primary = Color(0xFF0F766E);

  /// Darker teal for selected navigation labels and pressed states.
  static const Color primaryDark = Color(0xFF115E59);

  /// Mint tint for icon tiles, chips and the navigation indicator.
  static const Color primaryContainer = Color(0xFFD7F3EA);

  /// Deep teal from the icon background: app bar and the home header.
  static const Color ink = Color(0xFF032A2A);

  /// Slightly lighter ink for panels placed on the ink header.
  static const Color inkRaised = Color(0xFF0A3A39);

  /// Mint from the icon hand. Decorative use on dark surfaces only.
  static const Color mint = Color(0xFF4CC4A1);

  /// Pale mint from the icon sound waves. Text and lines on dark surfaces.
  static const Color mintSoft = Color(0xFFA8E6CF);

  /// Warm off-white from the icon ear. Highlights on dark surfaces.
  static const Color cream = Color(0xFFF8F4EE);

  // Supporting
  static const Color success = Color(0xFF059669);
  static const Color successContainer = Color(0xFFD9F2E8);
  static const Color live = Color(0xFFDC2626);

  // Neutrals
  static const Color background = Color(0xFFF3F6F5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color outline = Color(0xFFDCE5E2);
  static const Color textPrimary = Color(0xFF0B1F1E);
  static const Color textSecondary = Color(0xFF475A58);

  /// 4.8:1 on [background], 5.3:1 on white (WCAG AA for small text).
  static const Color textMuted = Color(0xFF5E7072);
  static const Color onDark = Color(0xFFFFFFFF);
  static const Color onDarkMuted = Color(0xFFB5D1CA);

  // 3D signer (library, home and practice). Lit by the painter, so these
  // are the base tones before light and shade.
  /// Warm medium skin tone for the hands, face and neck.
  static const Color avatarSkin = Color(0xFFC98E6B);

  /// Teal shirt with long sleeves: the hands stand out against it.
  static const Color avatarShirt = Color(0xFF13615B);
  static const Color avatarHair = Color(0xFF2A2320);

  /// Eyes and mouth.
  static const Color avatarFeature = Color(0xFF3B2622);

  /// Studio backdrop behind the signer, top and bottom of the gradient.
  static const Color avatarBackdropTop = Color(0xFFF4F8F7);
  static const Color avatarBackdropBottom = Color(0xFFDCE9E5);
}
