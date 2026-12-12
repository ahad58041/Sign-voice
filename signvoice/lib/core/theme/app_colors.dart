import 'package:flutter/material.dart';

/// Colour tokens for SignVoice: the pastel bento design of plan 14.13 (D18).
///
/// This is the only file with hex values. Widgets read roles from
/// `Theme.of(context).colorScheme`, the text theme or `AppPalette`, so the
/// light and the dark theme both work; only the camera screens, which are
/// dark in both themes, use the camera chrome tokens below directly.
///
/// Contrast (WCAG, measured 12 Dec 2026; the theme contrast test checks it):
/// body text 9.0 (light) and 12.7 (dark), captions 6.1 and 6.6, sign
/// accent text on its tint 5.8 to 8.7, hero subtitle 9.9 and 6.7, phrase
/// bar 14.9, outlines 3.7 to 4.4.
abstract final class AppColors {
  // Light theme neutrals.
  static const Color lightBackground = Color(0xFFFAF9F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightContainerLow = Color(0xFFFAF9F6);
  static const Color lightContainer = Color(0xFFF4F3EF);
  static const Color lightContainerHigh = Color(0xFFEEEDE8);
  static const Color lightContainerHighest = Color(0xFFE8E6E1);

  /// Card borders and dividers (decorative).
  static const Color lightOutlineVariant = Color(0xFFECEAE5);

  /// Borders of controls (switches, segmented buttons): 3.9:1 on white.
  static const Color lightOutline = Color(0xFF80808A);
  static const Color lightTextPrimary = Color(0xFF0E0E10);
  static const Color lightTextSecondary = Color(0xFF45454D);

  /// 6.1:1 on the light background.
  static const Color lightTextMuted = Color(0xFF5E5E66);
  static const Color lightError = Color(0xFFB42318);

  // Dark theme neutrals (Material: a soft near-black, raised means lighter).
  static const Color darkBackground = Color(0xFF121214);
  static const Color darkSurface = Color(0xFF1C1C1F);
  static const Color darkContainerLow = Color(0xFF18181B);
  static const Color darkContainer = Color(0xFF1C1C1F);
  static const Color darkContainerHigh = Color(0xFF232327);
  static const Color darkContainerHighest = Color(0xFF2A2A2F);
  static const Color darkOutlineVariant = Color(0xFF2C2C31);

  /// 4.0:1 on the dark surface.
  static const Color darkOutline = Color(0xFF7A7A84);
  static const Color darkTextPrimary = Color(0xFFF4F4F5);
  static const Color darkTextSecondary = Color(0xFFD4D4D8);

  /// 6.6:1 on the dark surface, 7.3:1 on the dark background.
  static const Color darkTextMuted = Color(0xFFA1A1AA);
  static const Color darkError = Color(0xFFF87171);

  // Ink and bone: the hero tile (ink in light, bone in dark) and the
  // camera chrome (always ink).
  static const Color ink = Color(0xFF0E0E10);
  static const Color inkRaised = Color(0xFF1C1C1F);
  static const Color bone = Color(0xFFF5F3EE);
  static const Color boneRaised = Color(0xFFE9E6DF);

  /// Secondary text on bone: 6.7:1.
  static const Color boneMuted = Color(0xFF55555C);
  static const Color onDark = Color(0xFFFFFFFF);

  /// Secondary text on ink: 9.9:1, and 8.7:1 on inkRaised.
  static const Color onDarkMuted = Color(0xFFB9B9C0);

  /// Lines and highlights on the camera view (replaces the old mint).
  static const Color accentOnDark = Color(0xFF9CC4F2);

  /// Background of the phrase bar while a new phrase lands: 14.9:1 with
  /// white, 7.7:1 with [onDarkMuted] (the phrase bar needs 7:1).
  static const Color phraseHighlight = Color(0xFF2A1A5E);

  /// The "Live" indicator and tracking warnings on the camera view.
  static const Color live = Color(0xFFDC2626);

  // Sign tints: container, text on it, accent text on it.
  static const Color roseLight = Color(0xFFFFDCE6);
  static const Color onRoseLight = Color(0xFF3D0F1E);
  static const Color roseAccentLight = Color(0xFF9B2C4E);
  static const Color roseDark = Color(0xFF34171F);
  static const Color onRoseDark = Color(0xFFFFE4EC);
  static const Color roseAccentDark = Color(0xFFF2A7BF);

  static const Color skyLight = Color(0xFFCDE3FF);
  static const Color onSkyLight = Color(0xFF0E2440);
  static const Color skyAccentLight = Color(0xFF1D4E89);
  static const Color skyDark = Color(0xFF132338);
  static const Color onSkyDark = Color(0xFFE0EDFF);
  static const Color skyAccentDark = Color(0xFF9CC4F2);

  static const Color lilacLight = Color(0xFFE7DDFF);
  static const Color onLilacLight = Color(0xFF2A1A5E);
  static const Color lilacAccentLight = Color(0xFF5B3FA8);
  static const Color lilacDark = Color(0xFF221B38);
  static const Color onLilacDark = Color(0xFFEEE8FF);
  static const Color lilacAccentDark = Color(0xFFC3B1F5);

  static const Color peachLight = Color(0xFFFFD9C7);
  static const Color onPeachLight = Color(0xFF3D1708);
  static const Color peachAccentLight = Color(0xFF8A3B1C);
  static const Color peachDark = Color(0xFF321E16);
  static const Color onPeachDark = Color(0xFFFFE6DA);
  static const Color peachAccentDark = Color(0xFFF2AE8F);

  // The Home hand (plan 14.13 step 4). Bands are blended over the panel
  // behind the hand, so each set belongs to one panel colour.
  static const Color handBoneOnInk = Color(0xFFC3B1F5);
  static const Color handJointOnInk = Color(0xFFFFFFFF);
  static const Color handCornerOnInk = Color(0xFF9CC4F2);
  static const Color handBoneOnBone = Color(0xFF3B2585);
  static const Color handJointOnBone = Color(0xFF0E0E10);
  static const Color handCornerOnBone = Color(0xFF0E2440);

  // 3D signer (library, home and practice).
  /// Studio backdrop behind the signer, top and bottom of the gradient.
  /// Painted into the clips too: must match `BACKDROP` in
  /// `tools/avatar/pack.py`.
  static const Color avatarBackdropTop = Color(0xFFF4F8F7);
  static const Color avatarBackdropBottom = Color(0xFFDCE9E5);

  // Old names, kept only until plan 14.13 step 7 moves their last users
  // to the roles above. They point at the new colours.
  static const Color primary = ink;
  static const Color primaryDark = phraseHighlight;
  static const Color primaryContainer = lilacLight;
  static const Color success = skyAccentLight;
  static const Color successContainer = skyLight;
  static const Color background = lightBackground;
  static const Color textPrimary = lightTextPrimary;
  static const Color textSecondary = lightTextSecondary;
  static const Color textMuted = lightTextMuted;
  static const Color mint = accentOnDark;
  static const Color mintSoft = accentOnDark;
  static const Color cream = onDark;
  static const Color surface = lightSurface;
  static const Color outline = lightOutlineVariant;
}
