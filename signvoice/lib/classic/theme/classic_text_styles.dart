import 'package:flutter/material.dart';

import 'package:signvoice/classic/theme/classic_theme.dart';

/// Custom text styles for key copy.
///
/// Everything else uses the global text theme defined in `ClassicTheme` and is
/// read through `Theme.of(context).textTheme`. These styles carry no colour,
/// so they work in both themes: the theme or the widget adds it.
abstract final class ClassicTextStyles {
  /// Screen heading: 24/32, bold (also the theme's headlineSmall).
  static const TextStyle heading = TextStyle(
    fontFamily: ClassicTheme.fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 32 / 24,
    letterSpacing: -0.6,
  );

  /// Body paragraph: 16/24, regular (also the theme's bodyLarge).
  static const TextStyle paragraph = TextStyle(
    fontFamily: ClassicTheme.fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 24 / 16,
    letterSpacing: 0,
  );
}
