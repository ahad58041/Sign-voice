import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_colors.dart';

/// Custom text styles for key copy.
///
/// Everything else uses the global text theme defined in `AppTheme` and is
/// read through `Theme.of(context).textTheme`.
abstract final class AppTextStyles {
  /// Screen heading: 24 / bold.
  static const TextStyle heading = TextStyle(
    fontFamily: 'Figtree',
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.4,
    color: AppColors.textPrimary,
  );

  /// Body paragraph: 16 / regular.
  static const TextStyle paragraph = TextStyle(
    fontFamily: 'Figtree',
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
    letterSpacing: 0,
    color: AppColors.textSecondary,
  );
}
