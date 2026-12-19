import 'dart:async';

import 'package:flutter/material.dart';

import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/sign_tints.dart';
import 'package:signvoice/core/widgets/section_header.dart';
import 'package:signvoice/features/library/data/sign_demo_assets.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/domain/sign_demo.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_demo_view.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_step_row.dart';
import 'package:signvoice/features/practice/presentation/practice_screen.dart';

/// How to perform one sign (plan 14.14): the 3D signer, then each step as a
/// drawing with a few words, all on the first screen of a usual phone.
/// Below that, what the recogniser looks for. "Try it" stays at the bottom
/// and opens practice mode (plan 14.12).
class SignDetailScreen extends StatelessWidget {
  const SignDetailScreen({super.key, required this.sign});

  /// Keeps the page phone-shaped on tablets and in the browser.
  static const double _maxWidth = 560;

  final SignEntry sign;

  /// Pushes the detail page for [sign].
  static Future<void> open(BuildContext context, SignEntry sign) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SignDetailScreen(sign: sign)),
    );
  }

  void _speak(BuildContext context) {
    final services = AppScope.of(context);
    unawaited(
      services.tts.speak(
        sign.spokenText,
        rate: services.settings.ttsRate,
        pitch: services.settings.ttsPitch,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _Bar(sign: sign, onHear: () => _speak(context)),
      body: SafeArea(
        top: false,
        bottom: false,
        child: FutureBuilder<SignDemoSet>(
          future: SignDemoAssets.load(DefaultAssetBundle.of(context)),
          builder: (context, snapshot) => _Page(
            sign: sign,
            demo: snapshot.data?[sign.id],
            loading: snapshot.connectionState != ConnectionState.done,
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.sm,
            AppSpacing.screen,
            0,
          ),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: FilledButton.icon(
                onPressed: () => PracticeScreen.open(context, sign),
                icon: const Icon(Icons.videocam_rounded),
                label: const Text('Try it'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Back" and "Hear it", both with words.
class _Bar extends StatelessWidget implements PreferredSizeWidget {
  const _Bar({required this.sign, required this.onHear});

  final SignEntry sign;
  final VoidCallback onHear;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pill = FilledButton.styleFrom(
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      shape: const StadiumBorder(),
      backgroundColor: theme.colorScheme.surface,
      foregroundColor: theme.colorScheme.onSurface,
      textStyle: theme.textTheme.labelLarge,
    );

    // Like Flutter's own app bar titles, the bar grows only a little.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: AppSpacing.screen,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _Fit(
              child: FilledButton.icon(
                style: pill,
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text('Back'),
              ),
            ),
            _Fit(
              child: Semantics(
                button: true,
                label: 'Hear "${sign.spokenText}"',
                onTap: onHear,
                excludeSemantics: true,
                child: FilledButton.icon(
                  style: pill,
                  onPressed: onHear,
                  icon: const Icon(Icons.volume_up_rounded),
                  label: const Text('Hear it'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shrinks a bar button a little when both do not fit side by side.
class _Fit extends StatelessWidget {
  const _Fit({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Flexible(
    child: FittedBox(fit: BoxFit.scaleDown, child: child),
  );
}

/// The scrolling part of the page.
class _Page extends StatelessWidget {
  const _Page({required this.sign, required this.demo, required this.loading});

  /// The signer's share of the height, within the widths below.
  static const double _signerShare = 0.32;
  static const double _widest = 1.65;
  static const double _tallest = 1.1;

  final SignEntry sign;

  /// Null while loading, or if the recordings cannot be read: the words
  /// are still there.
  final SignDemo? demo;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final demo = this.demo;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - AppSpacing.screen * 2).clamp(
          0.0,
          SignDetailScreen._maxWidth,
        );
        final side = (constraints.maxWidth - width) / 2;
        final aspectRatio = (width / (constraints.maxHeight * _signerShare))
            .clamp(_tallest, _widest);

        return ListView(
          padding: EdgeInsets.fromLTRB(side, 0, side, AppSpacing.xxl),
          children: [
            Semantics(
              header: true,
              child: Text(
                sign.displayText,
                style: theme.textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (demo != null)
              SignDemoView(
                signId: sign.id,
                demo: demo,
                signName: sign.displayText,
                aspectRatio: aspectRatio,
              )
            else if (loading)
              AspectRatio(aspectRatio: aspectRatio),
            const SizedBox(height: AppSpacing.lg),
            for (final (i, step) in sign.steps.indexed) ...[
              if (i > 0) const SizedBox(height: AppSpacing.md),
              SignStepRow(
                number: i + 1,
                step: step,
                tint: SignTints.forSign(sign.id),
                demo: demo,
                signId: sign.id,
              ),
            ],
            if (sign.hands == 2) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                'The pictures show one hand. Use both.',
                style: theme.textTheme.bodyLarge,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            _PracticeCount(signId: sign.id),
            const SizedBox(height: AppSpacing.section),
            const SectionHeader(title: 'What the camera looks for'),
            Card(
              child: Column(
                children: [
                  _Feature(
                    icon: Icons.back_hand_outlined,
                    label: 'Handshape',
                    value: sign.handshape,
                  ),
                  const Divider(indent: 56),
                  _Feature(
                    icon: Icons.accessibility_new_rounded,
                    label: 'Location',
                    value: sign.location,
                  ),
                  const Divider(indent: 56),
                  _Feature(
                    icon: Icons.swipe_rounded,
                    label: 'Movement',
                    value: sign.movement,
                  ),
                  const Divider(indent: 56),
                  const _Feature(
                    icon: Icons.pause_rounded,
                    label: 'Start and finish',
                    value: 'Hands resting at your sides',
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One thing the recogniser looks for.
class _Feature extends StatelessWidget {
  const _Feature({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
    );
  }
}

/// How often this sign was practised successfully, from the repository.
class _PracticeCount extends StatelessWidget {
  const _PracticeCount({required this.signId});

  final String signId;

  @override
  Widget build(BuildContext context) {
    final practice = AppScope.of(context).practice;
    return ListenableBuilder(
      listenable: practice,
      builder: (context, _) => FutureBuilder<Map<String, int>>(
        future: practice.successCounts(),
        builder: (context, snapshot) {
          final count = snapshot.data?[signId] ?? 0;
          return Text(switch (count) {
            0 => 'Not practised yet',
            1 => 'Signed correctly once in practice',
            _ => 'Signed correctly $count times in practice',
          }, style: Theme.of(context).textTheme.bodyMedium);
        },
      ),
    );
  }
}
