import 'package:flutter/material.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';

/// Featured card that leads into the live camera translation.
class LiveTranslationCard extends StatelessWidget {
  const LiveTranslationCard({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F082F3A),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.asset(
                  AppAssets.heroSigningHands,
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.2),
                  semanticLabel: 'Hands forming a sign in front of the chest',
                ),
              ),
              // Fades the photo into the card colour so the text below reads
              // as part of the same surface. It runs 2 px past the photo so
              // no edge of the photo shows.
              const Positioned(
                left: 0,
                right: 0,
                top: 0,
                bottom: -2,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.5, 0.95],
                      colors: [Color(0x00082F3A), AppColors.ink],
                    ),
                  ),
                ),
              ),
              const Positioned(
                top: AppSpacing.lg,
                left: AppSpacing.lg,
                child: _StatusPill(label: 'Offline ready'),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.xs,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Live translation',
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.onDark,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Recognises 50 everyday signs and speaks them in under '
                  'two seconds.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.onDarkMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onStart,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.ink,
                    ),
                    icon: const Icon(Icons.videocam_rounded),
                    label: const Text('Start translating'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: const Color(0xCC082F3A),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x33FFFFFF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFF34D399),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.onDark,
            ),
          ),
        ],
      ),
    );
  }
}
