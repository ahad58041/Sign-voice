import 'package:flutter/material.dart';

import 'package:signvoice/classic/theme/classic_colors.dart';

/// One pastel tint: a container colour, text on it, and accent text on it.
@immutable
class ClassicSignTint {
  /// Creates a tint.
  const ClassicSignTint({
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
abstract final class ClassicSignTints {
  static const ClassicSignTint roseLight = ClassicSignTint(
    container: ClassicColors.roseLight,
    onContainer: ClassicColors.onRoseLight,
    accent: ClassicColors.roseAccentLight,
  );
  static const ClassicSignTint skyLight = ClassicSignTint(
    container: ClassicColors.skyLight,
    onContainer: ClassicColors.onSkyLight,
    accent: ClassicColors.skyAccentLight,
  );
  static const ClassicSignTint lilacLight = ClassicSignTint(
    container: ClassicColors.lilacLight,
    onContainer: ClassicColors.onLilacLight,
    accent: ClassicColors.lilacAccentLight,
  );
  static const ClassicSignTint peachLight = ClassicSignTint(
    container: ClassicColors.peachLight,
    onContainer: ClassicColors.onPeachLight,
    accent: ClassicColors.peachAccentLight,
  );
  static const ClassicSignTint roseDark = ClassicSignTint(
    container: ClassicColors.roseDark,
    onContainer: ClassicColors.onRoseDark,
    accent: ClassicColors.roseAccentDark,
  );
  static const ClassicSignTint skyDark = ClassicSignTint(
    container: ClassicColors.skyDark,
    onContainer: ClassicColors.onSkyDark,
    accent: ClassicColors.skyAccentDark,
  );
  static const ClassicSignTint lilacDark = ClassicSignTint(
    container: ClassicColors.lilacDark,
    onContainer: ClassicColors.onLilacDark,
    accent: ClassicColors.lilacAccentDark,
  );
  static const ClassicSignTint peachDark = ClassicSignTint(
    container: ClassicColors.peachDark,
    onContainer: ClassicColors.onPeachDark,
    accent: ClassicColors.peachAccentDark,
  );

  /// The four tints of each theme, in the order rose, sky, lilac, peach.
  static const List<ClassicSignTint> light = [
    roseLight,
    skyLight,
    lilacLight,
    peachLight,
  ];

  /// See [light].
  static const List<ClassicSignTint> dark = [
    roseDark,
    skyDark,
    lilacDark,
    peachDark,
  ];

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
  static ClassicSignTint forSign(String id, Brightness brightness) {
    final tints = brightness == Brightness.dark ? dark : light;
    final index = _bySign[id] ?? id.codeUnits.fold<int>(0, (a, b) => a + b) % 4;
    return tints[index];
  }
}
