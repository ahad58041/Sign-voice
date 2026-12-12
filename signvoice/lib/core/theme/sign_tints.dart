import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_colors.dart';

/// One pastel tint: a container colour, text on it, and accent text on it.
@immutable
class SignTint {
  /// Creates a tint.
  const SignTint({
    required this.container,
    required this.onContainer,
    required this.accent,
  });

  /// Tile background.
  final Color container;

  /// Main text and icons on [container].
  final Color onContainer;

  /// Secondary text (eyebrows, captions) on [container].
  final Color accent;
}

/// Gives every sign one tint wherever it appears: Home tiles, recent
/// translations and History (plan 14.13). The sign's name is always shown
/// next to the colour, so colour is never the only clue.
abstract final class SignTints {
  static const SignTint roseLight = SignTint(
    container: AppColors.roseLight,
    onContainer: AppColors.onRoseLight,
    accent: AppColors.roseAccentLight,
  );
  static const SignTint skyLight = SignTint(
    container: AppColors.skyLight,
    onContainer: AppColors.onSkyLight,
    accent: AppColors.skyAccentLight,
  );
  static const SignTint lilacLight = SignTint(
    container: AppColors.lilacLight,
    onContainer: AppColors.onLilacLight,
    accent: AppColors.lilacAccentLight,
  );
  static const SignTint peachLight = SignTint(
    container: AppColors.peachLight,
    onContainer: AppColors.onPeachLight,
    accent: AppColors.peachAccentLight,
  );
  static const SignTint roseDark = SignTint(
    container: AppColors.roseDark,
    onContainer: AppColors.onRoseDark,
    accent: AppColors.roseAccentDark,
  );
  static const SignTint skyDark = SignTint(
    container: AppColors.skyDark,
    onContainer: AppColors.onSkyDark,
    accent: AppColors.skyAccentDark,
  );
  static const SignTint lilacDark = SignTint(
    container: AppColors.lilacDark,
    onContainer: AppColors.onLilacDark,
    accent: AppColors.lilacAccentDark,
  );
  static const SignTint peachDark = SignTint(
    container: AppColors.peachDark,
    onContainer: AppColors.onPeachDark,
    accent: AppColors.peachAccentDark,
  );

  /// The four tints of each theme, in the order rose, sky, lilac, peach.
  static const List<SignTint> light = [
    roseLight,
    skyLight,
    lilacLight,
    peachLight,
  ];

  /// See [light].
  static const List<SignTint> dark = [roseDark, skyDark, lilacDark, peachDark];

  /// Index into [light] or [dark] for each catalogue sign.
  static const Map<String, int> _bySign = {
    'hello': 0,
    'thank_you': 1,
    'please': 2,
    'yes': 3,
    'no': 0,
    'water': 1,
    'bye': 2,
    'sick': 3,
  };

  /// The tint of the sign [id] in the theme of [brightness].
  ///
  /// An id that is not in the catalogue (a history row from an older model)
  /// gets a stable tint from its characters. The sum of UTF-16 code units
  /// is used instead of `String.hashCode`, which may differ between the
  /// phone and the web build.
  static SignTint forSign(String id, Brightness brightness) {
    final tints = brightness == Brightness.dark ? dark : light;
    final index = _bySign[id] ?? id.codeUnits.fold<int>(0, (a, b) => a + b) % 4;
    return tints[index];
  }
}
