import 'package:flutter/material.dart';

import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_palette.dart';
import 'package:signvoice/features/home/domain/greeting.dart';

/// Today's date and a greeting by time of day, with the display name when
/// one is stored (plan 2.3, 14.13).
class HomeGreeting extends StatelessWidget {
  const HomeGreeting({super.key, required this.now});

  /// The moment the screen was built.
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final name = AppScope.of(context).settings.displayName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          longDate(now),
          style: textTheme.labelLarge?.copyWith(
            color: AppPalette.of(context).textMuted,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          header: true,
          child: Text(greetingFor(now, name), style: textTheme.displaySmall),
        ),
      ],
    );
  }
}
