import 'package:flutter/material.dart';

import 'package:signvoice/classic/home/greeting.dart';
import 'package:signvoice/classic/theme/classic_palette.dart';
import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/constants/app_spacing.dart';

/// Today's date and a greeting by time of day, with the display name when
/// one is stored (plan 2.3, 14.13).
class ClassicHomeGreeting extends StatelessWidget {
  const ClassicHomeGreeting({super.key, required this.now});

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
            color: ClassicPalette.of(context).textMuted,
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
