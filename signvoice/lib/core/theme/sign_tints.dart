import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_colors.dart';

/// One folder colour and the text colour that reads best on it.
@immutable
class SignTint {
  /// Creates a tint.
  const SignTint({required this.container, required this.onContainer});

  /// Folder or tile background.
  final Color container;

  /// Text and icons on [container].
  final Color onContainer;
}

/// Gives every sign one folder colour wherever it appears (plan 14.14). The
/// sign's name is always shown next to the colour, so colour is never the
/// only clue. The folders are the same in the light and the dark theme.
abstract final class SignTints {
  static const SignTint orange = SignTint(
    container: AppColors.orange,
    onContainer: AppColors.folderInk,
  );
  static const SignTint indigo = SignTint(
    container: AppColors.indigo,
    onContainer: AppColors.white,
  );
  static const SignTint mint = SignTint(
    container: AppColors.mint,
    onContainer: AppColors.folderInk,
  );
  static const SignTint teal = SignTint(
    container: AppColors.teal,
    onContainer: AppColors.white,
  );
  static const SignTint lime = SignTint(
    container: AppColors.lime,
    onContainer: AppColors.folderInk,
  );
  static const SignTint magenta = SignTint(
    container: AppColors.magenta,
    onContainer: AppColors.folderInk,
  );

  /// The folder colours in the order they repeat down a stack. Of all
  /// orders this one keeps neighbours furthest apart for people with red,
  /// green or blue colour blindness.
  static const List<SignTint> all = [orange, indigo, mint, teal, lime, magenta];

  /// Index into [all] for each catalogue sign, in the order of the Signs tab.
  static const Map<String, int> _bySign = {
    'hello': 0,
    'thank_you': 1,
    'please': 2,
    'bye': 3,
    'yes': 4,
    'no': 5,
    'water': 0,
    'sick': 1,
  };

  /// The tint of the sign [id].
  ///
  /// An id that is not in the catalogue (a history row from an older model)
  /// gets a stable tint from its characters. The sum of UTF-16 code units
  /// is used instead of `String.hashCode`, which may differ between the
  /// phone and the web build.
  static SignTint forSign(String id) {
    final index = _bySign[id] ?? id.codeUnits.fold<int>(0, (a, b) => a + b);
    return all[index % all.length];
  }
}
