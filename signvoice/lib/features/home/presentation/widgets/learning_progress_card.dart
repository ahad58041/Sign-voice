import 'package:flutter/material.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';

/// Shows how far the user is through the current practice set.
class LearningProgressCard extends StatelessWidget {
  const LearningProgressCard({
    super.key,
    required this.setName,
    required this.practised,
    required this.total,
    required this.onContinue,
  });

  final String setName;
  final int practised;
  final int total;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final progress = total == 0 ? 0.0 : practised / total;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Image.asset(
              AppAssets.signOfTheDay,
              width: 96,
              height: 112,
              fit: BoxFit.cover,
              alignment: const Alignment(0.1, -0.4),
              semanticLabel: 'A student practising a sign in class',
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CONTINUE PRACTICE',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(setName, style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  '$practised of $total signs practised',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          color: AppColors.success,
                          backgroundColor: AppColors.successContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      '${(progress * 100).round()}%',
                      style: textTheme.labelLarge,
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onContinue,
            tooltip: 'Continue practice',
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}
