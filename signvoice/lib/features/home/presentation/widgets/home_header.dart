import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/core/theme/app_text_styles.dart';
import 'package:signvoice/core/widgets/hand_landmarks_illustration.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';

/// Dark band at the top of the dashboard that continues the app bar: what
/// SignVoice does, a landmark illustration, the main action and three facts.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.onStart});

  /// Called by the "Start translating" button.
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(AppRadius.header),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.sm,
          AppSpacing.screen,
          AppSpacing.xxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Task 2.5: style read from the global theme.
            Text(
              'ASL to speech',
              style: textTheme.labelLarge?.copyWith(color: AppColors.mintSoft),
            ),
            const SizedBox(height: AppSpacing.sm),
            // Task 2.3: heading with a custom 24 / bold TextStyle.
            Semantics(
              header: true,
              child: Text(
                'Turn signs into speech',
                style: AppTextStyles.heading.copyWith(color: AppColors.onDark),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            // Task 2.4: paragraph with a custom 16 / regular TextStyle.
            Text(
              'Point the camera at someone signing. SignVoice recognises the '
              'sign on this phone and says it out loud, with no internet '
              'needed.',
              style: AppTextStyles.paragraph.copyWith(
                color: AppColors.onDarkMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const _Viewfinder(),
            const SizedBox(height: AppSpacing.xl),
            FilledButton.icon(
              onPressed: onStart,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.cream,
                foregroundColor: AppColors.ink,
              ),
              icon: const Icon(Icons.videocam_outlined),
              label: const Text('Start translating'),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.xl,
              runSpacing: AppSpacing.sm,
              children: [
                _Fact(
                  icon: Icons.sign_language_outlined,
                  label: '${SignCatalogue.length} ASL signs',
                ),
                const _Fact(
                  icon: Icons.wifi_off_rounded,
                  label: 'Works offline',
                ),
                const _Fact(
                  icon: Icons.lock_outline_rounded,
                  label: 'No account',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Panel with the landmark drawing and a sample recognised phrase.
class _Viewfinder extends StatelessWidget {
  const _Viewfinder();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      label:
          'Illustration: the camera tracks 21 points on the hand and '
          'shows the recognised word, Hello.',
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.inkRaised,
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          child: Stack(
            children: [
              const Positioned.fill(
                bottom: 40,
                child: HandLandmarksIllustration(),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: AppSpacing.lg,
                child: Center(
                  child: ExcludeSemantics(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.cream,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.volume_up_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              'Hello',
                              style: textTheme.titleSmall?.copyWith(
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small icon and label on the dark header.
class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: AppColors.mint),
        const SizedBox(width: AppSpacing.xs + 2),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: AppColors.onDarkMuted),
        ),
      ],
    );
  }
}
