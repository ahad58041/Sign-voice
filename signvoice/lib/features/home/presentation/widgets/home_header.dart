import 'dart:async';

import 'package:flutter/material.dart';

import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_palette.dart';
import 'package:signvoice/core/theme/app_text_styles.dart';
import 'package:signvoice/core/widgets/hand_landmarks_illustration.dart';

/// The hero tile on Home: what SignVoice does, the animated hand with a
/// sample phrase, and the main action (plan 14.13). Ink on the light
/// theme, bone on the dark theme.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.onStart});

  /// Called by the "Start translating" button.
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = AppPalette.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.hero,
        borderRadius: BorderRadius.circular(AppRadius.header),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'ASL to speech',
              style: textTheme.labelLarge?.copyWith(color: palette.onHeroMuted),
            ),
            const SizedBox(height: AppSpacing.sm),
            Semantics(
              header: true,
              child: Text(
                'Turn signs into speech',
                style: AppTextStyles.heading.copyWith(color: palette.onHero),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Point the camera at someone signing. SignVoice recognises the '
              'sign on this phone and says it out loud, with no internet '
              'needed.',
              style: AppTextStyles.paragraph.copyWith(
                color: palette.onHeroMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const _Viewfinder(),
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              onPressed: onStart,
              style: FilledButton.styleFrom(
                backgroundColor: palette.heroAction,
                foregroundColor: palette.onHeroAction,
                minimumSize: const Size.fromHeight(56),
                shape: const StadiumBorder(),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: Text('Start translating')),
                  SizedBox(width: AppSpacing.sm),
                  Icon(Icons.arrow_forward_rounded, size: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Panel with the animated hand and a sample recognised phrase. The phrase
/// pill is a real button: it speaks "Hello" with the app's voice settings,
/// so users can hear what a translation sounds like.
///
/// The hand sits above the pill, never under it, so at large text the
/// taller pill pushes the hand up instead of covering its wrist.
class _Viewfinder extends StatelessWidget {
  const _Viewfinder();

  void _speakSample(BuildContext context) {
    final services = AppScope.of(context);
    unawaited(
      services.tts.speak(
        'Hello',
        rate: services.settings.ttsRate,
        pitch: services.settings.ttsPitch,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = AppPalette.of(context);

    return AspectRatio(
      aspectRatio: 6 / 5,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.heroPanel,
          borderRadius: BorderRadius.circular(AppRadius.tile),
        ),
        child: Column(
          children: [
            Expanded(
              child: Semantics(
                label: 'Illustration: the camera tracks 21 points on the hand.',
                child: HandLandmarksIllustration(colors: palette.hand),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            // Its own button node; without `container` the tap action
            // merges into the header and TalkBack reads one big block.
            Semantics(
              container: true,
              button: true,
              child: Tooltip(
                message: 'Hear a sample: Hello',
                child: Material(
                  color: palette.samplePill,
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _speakSample(context),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xl,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.volume_up_rounded,
                              size: 20,
                              color: palette.samplePillIcon,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              'Hello',
                              style: textTheme.titleSmall?.copyWith(
                                color: palette.onSamplePill,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}
