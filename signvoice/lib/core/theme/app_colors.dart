import 'package:flutter/material.dart';

/// Colour tokens for SignVoice: the folder design of plan 14.14 (D19).
///
/// This is the only file with hex values. Widgets read roles from
/// `Theme.of(context).colorScheme`, the text theme, `AppPalette` or
/// `SignTints`, so the light and the dark theme both work; only the camera
/// screens, which are dark in both themes, use the camera chrome tokens
/// below directly.
///
/// The palette is cream, blue, sage, teal and forest green with yellow.
/// `test/domain/theme_contrast_test.dart` checks every pair.
abstract final class AppColors {
  // Light theme neutrals.
  static const Color lightBackground = Color(0xFFFFF9F0);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightContainerLow = Color(0xFFFFF9F0);
  static const Color lightContainer = Color(0xFFF6F0E6);
  static const Color lightContainerHigh = Color(0xFFF1EADE);
  static const Color lightContainerHighest = Color(0xFFE9E2D5);

  /// Card borders and dividers (decorative).
  static const Color lightOutlineVariant = Color(0xFFDDD9CE);

  /// Borders of controls (switches, segmented buttons), at least 3:1.
  static const Color lightOutline = Color(0xFF6C7875);
  static const Color lightTextPrimary = Color(0xFF152434);
  static const Color lightTextSecondary = Color(0xFF2B2F2D);
  static const Color lightTextMuted = Color(0xFF47525C);
  static const Color lightError = Color(0xFFA81E14);

  // Dark theme neutrals: forest green, raised means lighter.
  static const Color darkBackground = Color(0xFF082412);
  static const Color darkSurface = Color(0xFF16382A);
  static const Color darkContainerLow = Color(0xFF0F2D1E);
  static const Color darkContainer = Color(0xFF16382A);
  static const Color darkContainerHigh = Color(0xFF1C4233);
  static const Color darkContainerHighest = Color(0xFF234D3C);
  static const Color darkOutlineVariant = Color(0xFF3A5A4A);
  static const Color darkOutline = Color(0xFF86A796);
  static const Color darkTextPrimary = Color(0xFFFFF9F0);
  static const Color darkTextSecondary = Color(0xFFE6ECE2);
  static const Color darkTextMuted = Color(0xFFC3D1C7);
  static const Color darkError = Color(0xFFFFB0A6);

  // Brand: teal on light grounds, yellow on forest green.
  static const Color teal = Color(0xFF0B5B57);
  static const Color yellow = Color(0xFFFFE07A);
  static const Color white = Color(0xFFFFFFFF);

  // Camera chrome and splash, the same in both themes.
  static const Color ink = Color(0xFF082412);
  static const Color inkRaised = Color(0xFF10331F);
  static const Color onDark = Color(0xFFFFFFFF);
  static const Color onDarkMuted = Color(0xFFCBD8CE);

  /// Lines and highlights on the camera view.
  static const Color accentOnDark = yellow;

  /// Background of the phrase bar while a new phrase lands (needs 7:1).
  static const Color phraseHighlight = Color(0xFF0B3F33);

  /// The "Live" indicator and tracking warnings on the camera view.
  static const Color live = Color(0xFFDC2626);

  // Folder colours: the folder, text on it, secondary text on it.
  static const Color blue = Color(0xFFACC8E5);
  static const Color onBlue = Color(0xFF152434);
  static const Color blueAccent = Color(0xFF1E3A57);
  static const Color sage = Color(0xFFD0DFB9);
  static const Color onSage = Color(0xFF2B2F2D);
  static const Color sageAccent = Color(0xFF38442B);
  static const Color paper = Color(0xFFFFFFFF);
  static const Color onPaper = Color(0xFF152434);
  static const Color onTeal = Color(0xFFFFFFFF);
  static const Color tealAccent = Color(0xFFE3F3F1);

  // Material roles with no folder colour.
  static const Color secondaryLight = Color(0xFF1B4B7A);
  static const Color errorTintLight = Color(0xFFFFDAD4);
  static const Color onErrorTintLight = Color(0xFF5A1410);
  static const Color errorTintDark = Color(0xFF5A1A14);
  static const Color onErrorTintDark = Color(0xFFFFDAD4);

  /// Sound rings behind the Home hand.
  static const Color ringLight = blue;
  static const Color ringDark = Color(0xFF2C5A46);

  // Drawn hands: three skin tones with their shading, the line, the sleeve.
  static const Color skinMid = Color(0xFFC98F6B);
  static const Color skinMidShade = Color(0xFF8A5637);
  static const Color skinDeep = Color(0xFF8D5B3E);
  static const Color skinDeepShade = Color(0xFF573422);
  static const Color skinLight = Color(0xFFE2B08D);
  static const Color skinLightShade = Color(0xFFA87150);
  static const Color handLine = Color(0xFF152434);
  static const Color handShine = Color(0xFFFFF3E8);
  static const Color sleeve = teal;
  static const Color sleeveStripe = blue;

  // 3D signer (library and practice).
  /// Studio backdrop behind the signer, top and bottom of the gradient.
  /// Painted into the clips too: must match `BACKDROP` in
  /// `tools/avatar/pack.py`.
  static const Color avatarBackdropTop = Color(0xFFF6F5F2);
  static const Color avatarBackdropBottom = Color(0xFFE4E2DD);
}
