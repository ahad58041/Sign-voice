import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_colors.dart';

/// One folder colour: the folder, text on it, and secondary text on it.
@immutable
class SignTint {
  /// Creates a tint.
  const SignTint({
    required this.container,
    required this.onContainer,
    required this.accent,
  });

  /// Folder or tile background.
  final Color container;

  /// Main text and icons on [container].
  final Color onContainer;

  /// Secondary text (captions) on [container].
  final Color accent;
}

/// Gives every sign one folder colour wherever it appears (plan 14.14). The
/// sign's name is always shown next to the colour, so colour is never the
/// only clue. The folders are the same in the light and the dark theme.
abstract final class SignTints {
  static const SignTint blue = SignTint(
    container: AppColors.blue,
    onContainer: AppColors.onBlue,
    accent: AppColors.blueAccent,
  );
  static const SignTint sage = SignTint(
    container: AppColors.sage,
    onContainer: AppColors.onSage,
    accent: AppColors.sageAccent,
  );
  static const SignTint paper = SignTint(
    container: AppColors.paper,
    onContainer: AppColors.onPaper,
    accent: AppColors.teal,
  );
  static const SignTint teal = SignTint(
    container: AppColors.teal,
    onContainer: AppColors.onTeal,
    accent: AppColors.tealAccent,
  );

  /// The four folder colours, in the order they repeat down a stack.
  static const List<SignTint> all = [blue, sage, paper, teal];

  /// Index into [all] for each catalogue sign, in catalogue order.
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

  /// The tint of the sign [id].
  ///
  /// An id that is not in the catalogue (a history row from an older model)
  /// gets a stable tint from its characters. The sum of UTF-16 code units
  /// is used instead of `String.hashCode`, which may differ between the
  /// phone and the web build.
  static SignTint forSign(String id) {
    return all[_bySign[id] ?? id.codeUnits.fold<int>(0, (a, b) => a + b) % 4];
  }
}
