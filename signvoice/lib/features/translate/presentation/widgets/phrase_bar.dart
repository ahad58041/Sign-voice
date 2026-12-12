import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_colors.dart';

/// The one memorable element of the live screen (plan 14.4): the last
/// recognised phrase in large type, readable from 1.5 m.
///
/// White on the ink surfaces is above 7:1; each new phrase changes the
/// background once for [highlightTime] (no motion, CLAUDE.md section 7).
/// Screen readers announce the phrase as a live region.
class PhraseBar extends StatelessWidget {
  const PhraseBar({
    super.key,
    required this.phrase,
    required this.confidence,
    required this.highlighted,
    required this.speaking,
    required this.onReplay,
    required this.onToggleSpeech,
    this.notice,
  });

  /// The last phrase, or null before the first sign.
  final String? phrase;

  /// Model confidence of [phrase], 0 to 1.
  final double? confidence;

  /// True for a moment after each new phrase.
  final bool highlighted;

  /// Whether phrases are spoken automatically (the `auto_speak` setting).
  final bool speaking;

  final VoidCallback? onReplay;
  final VoidCallback onToggleSpeech;

  /// A hint above the phrase (no voice installed, volume off).
  final Widget? notice;

  /// How long a new phrase stays highlighted (plan 13.4: under 300 ms).
  static const Duration highlightTime = Duration(milliseconds: 280);

  /// Size of the phrase text (plan 14.4: at least 36 sp).
  static const double phraseSize = 40;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final current = phrase;
    final sure = confidence;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 90),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.phraseHighlight : AppColors.inkRaised,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.header),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?notice,
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      label: current == null
                          ? 'No sign yet'
                          : 'Recognised: $current',
                      excludeSemantics: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            current ?? 'Sign to begin',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.headlineMedium?.copyWith(
                              fontSize: phraseSize,
                              height: 1.15,
                              letterSpacing: -0.8,
                              color: current == null
                                  ? AppColors.onDarkMuted
                                  : AppColors.onDark,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            sure == null
                                ? 'One sign at a time, then rest your hands.'
                                : '${(sure * 100).round()} percent sure',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.onDarkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton(
                    tooltip: 'Say it again',
                    onPressed: onReplay,
                    color: AppColors.onDark,
                    disabledColor: AppColors.onDarkMuted.withValues(alpha: 0.5),
                    iconSize: 28,
                    icon: const Icon(Icons.replay_rounded),
                  ),
                  IconButton(
                    tooltip: speaking ? 'Mute speech' : 'Speak phrases',
                    onPressed: onToggleSpeech,
                    color: AppColors.onDark,
                    iconSize: 28,
                    icon: Icon(
                      speaking
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
