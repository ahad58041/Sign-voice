import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_colors.dart';

/// Colours the Material [ColorScheme] has no role for: the logo, the sound
/// rings behind the Home hand, and caption text (plan 14.14).
///
/// Read with `AppPalette.of(context)`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  /// Creates a palette. Use [light] or [dark].
  const AppPalette({
    required this.brand,
    required this.ring,
    required this.textMuted,
  });

  /// The light theme's palette.
  static const AppPalette light = AppPalette(
    brand: AppColors.teal,
    ring: AppColors.ringLight,
    textMuted: AppColors.lightTextMuted,
  );

  /// The dark theme's palette.
  static const AppPalette dark = AppPalette(
    brand: AppColors.yellow,
    ring: AppColors.ringDark,
    textMuted: AppColors.darkTextMuted,
  );

  /// The logo and the app name.
  final Color brand;

  /// The sound rings behind the Home hand (decorative).
  final Color ring;

  /// Captions and dates on the background or a surface.
  final Color textMuted;

  /// The palette of the theme around [context] (light if none is set).
  static AppPalette of(BuildContext context) {
    return Theme.of(context).extension<AppPalette>() ?? light;
  }

  @override
  AppPalette copyWith({Color? brand, Color? ring, Color? textMuted}) {
    return AppPalette(
      brand: brand ?? this.brand,
      ring: ring ?? this.ring,
      textMuted: textMuted ?? this.textMuted,
    );
  }

  @override
  AppPalette lerp(covariant ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      brand: Color.lerp(brand, other.brand, t)!,
      ring: Color.lerp(ring, other.ring, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
    );
  }
}
