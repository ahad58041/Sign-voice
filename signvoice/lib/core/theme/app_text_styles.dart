import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_theme.dart';

/// Custom text styles for key copy.
///
/// Everything else uses the global text theme defined in `AppTheme` and is
/// read through `Theme.of(context).textTheme`. These styles carry no colour,
/// so they work in both themes: the theme or the widget adds it.
abstract final class AppTextStyles {
  /// Screen heading: 24/32, bold (also the theme's headlineSmall).
  static const TextStyle heading = TextStyle(
    fontFamily: AppTheme.fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 32 / 24,
    letterSpacing: 0,
  );

  /// Body paragraph: 18/26, semi-bold (also the theme's bodyLarge).
  static const TextStyle paragraph = TextStyle(
    fontFamily: AppTheme.fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 26 / 18,
    letterSpacing: 0,
  );
}
