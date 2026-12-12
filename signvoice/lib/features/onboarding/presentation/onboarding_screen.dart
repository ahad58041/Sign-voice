import 'dart:async';

import 'package:flutter/material.dart';

import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/services/camera_permissions.dart';
import 'package:signvoice/core/services/settings_store.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/core/widgets/brand_mark.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_loop.dart';

/// First launch only (plan 14.3): what SignVoice does, the signs, how to
/// sign to the camera with the signing hand, then the camera permission.
///
/// The onboarding flag is set when the user leaves the permission step,
/// whatever the answer, so onboarding never traps anyone.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _pageCount = 4;

  final PageController _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    unawaited(
      _pages.nextPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      ),
    );
  }

  void _finish() => AppScope.of(context).settings.onboardingDone = true;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final last = _page == _pageCount - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (page) => setState(() => _page = page),
                children: [
                  const _Page(
                    icon: Icons.record_voice_over_outlined,
                    signId: 'hello',
                    title: 'Signs become speech',
                    body:
                        'Prop the phone up or hold it towards someone signing. '
                        'SignVoice recognises the sign and says it out loud, '
                        'so the people around you hear it.\n\nIt works one '
                        'way, from sign to speech, and everything runs on '
                        'this phone.',
                  ),
                  _Page(
                    icon: Icons.sign_language_outlined,
                    signId: 'thank_you',
                    title: '${SignCatalogue.length} ASL signs',
                    body:
                        'SignVoice knows ${SignCatalogue.length} everyday '
                        'signs of American Sign Language: '
                        '${SignCatalogue.all.map((s) => s.displayText).join(', ')}. '
                        'Sign one at a time and rest your hands between signs.',
                  ),
                  _Page(
                    icon: Icons.accessibility_new_rounded,
                    title: 'Get in view',
                    body:
                        'Stand 0.5 to 1.5 metres from the camera in good '
                        'light, with your head and shoulders in view.',
                    extra: ListenableBuilder(
                      listenable: services.settings,
                      builder: (context, _) =>
                          _HandChoice(settings: services.settings),
                    ),
                  ),
                  _PermissionPage(onDone: _finish),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.md,
                AppSpacing.screen,
                AppSpacing.xl,
              ),
              child: Row(
                children: [
                  _Dots(count: _pageCount, current: _page),
                  const SizedBox(width: AppSpacing.xl),
                  // The theme makes buttons full width, so this one fills
                  // the rest of the row.
                  Expanded(
                    child: last
                        ? const SizedBox(height: 52)
                        : FilledButton(
                            onPressed: _next,
                            child: const Text('Next'),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One onboarding page: the signer making a sign (or an icon tile), a
/// title and a paragraph.
class _Page extends StatelessWidget {
  const _Page({
    required this.icon,
    required this.title,
    required this.body,
    this.signId,
    this.extra,
  });

  final IconData icon;

  /// Sign the signer loops at the top of the page; the icon tile if null.
  final String? signId;
  final String title;
  final String body;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xxxl,
        AppSpacing.screen,
        AppSpacing.xl,
      ),
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: ExcludeSemantics(child: BrandMark(size: 40)),
        ),
        const SizedBox(height: AppSpacing.xxxl),
        if (signId case final id?)
          _SignerStage(signId: id)
        else
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox.square(
              dimension: 56,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(
                  icon,
                  size: 28,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.xl),
        Semantics(
          header: true,
          child: Text(title, style: theme.textTheme.headlineMedium),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(body, style: theme.textTheme.bodyLarge),
        if (extra != null) ...[const SizedBox(height: AppSpacing.xxl), extra!],
      ],
    );
  }
}

/// The signer on the studio backdrop, cropped to the head and hands.
class _SignerStage extends StatelessWidget {
  const _SignerStage({required this.signId});

  final String signId;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.lg);
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.avatarBackdropTop,
                AppColors.avatarBackdropBottom,
              ],
            ),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: SignLoop(
              signId: signId,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
          ),
        ),
      ),
    );
  }
}

/// "Which hand do you sign with?" (plan 14.3, feeds 4.4 step 2).
class _HandChoice extends StatelessWidget {
  const _HandChoice({required this.settings});

  final SettingsStore settings;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Which hand do you sign with?',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        SegmentedButton<DominantHand>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: DominantHand.right, label: Text('Right')),
            ButtonSegment(value: DominantHand.left, label: Text('Left')),
          ],
          selected: {settings.dominantHand},
          onSelectionChanged: (choice) => settings.dominantHand = choice.first,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'You can change this later in Settings.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// The camera permission step (plan 14.3).
class _PermissionPage extends StatefulWidget {
  const _PermissionPage({required this.onDone});

  final VoidCallback onDone;

  @override
  State<_PermissionPage> createState() => _PermissionPageState();
}

class _PermissionPageState extends State<_PermissionPage> {
  CameraPermission? _answer;
  bool _asking = false;

  Future<void> _ask() async {
    final permissions = AppScope.of(context).platform.cameraPermissions;
    setState(() => _asking = true);
    final answer = await permissions.request();
    if (!mounted) return;
    setState(() {
      _asking = false;
      _answer = answer;
    });
    if (answer == CameraPermission.granted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final theme = Theme.of(context);
    final onPhone = services.platform.supportsCamera;
    final answer = _answer;

    final String body;
    final Widget action;
    if (!onPhone) {
      body =
          'This browser preview has no camera. On the phone, SignVoice asks '
          'for the camera here.';
      action = FilledButton(
        onPressed: widget.onDone,
        child: const Text('Start using SignVoice'),
      );
    } else if (answer == CameraPermission.permanentlyDenied) {
      body =
          'Camera access is turned off for SignVoice. Turn it on in the app '
          'settings to translate signs.';
      action = FilledButton(
        onPressed: () =>
            unawaited(services.platform.cameraPermissions.openSettings()),
        child: const Text('Open settings'),
      );
    } else if (answer == CameraPermission.restricted) {
      body = 'A device policy blocks the camera on this phone.';
      action = FilledButton(
        onPressed: widget.onDone,
        child: const Text('Continue'),
      );
    } else {
      body = answer == CameraPermission.denied
          ? 'Without the camera SignVoice cannot see signs. The library, '
                'history and settings still work.'
          : 'SignVoice needs the camera to see signs. Frames are processed '
                'on this phone and never saved or uploaded.';
      action = FilledButton(
        onPressed: _asking ? null : () => unawaited(_ask()),
        child: Text(answer == null ? 'Allow camera' : 'Try again'),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.xxxl,
        AppSpacing.screen,
        AppSpacing.xl,
      ),
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: ExcludeSemantics(child: BrandMark(size: 40)),
        ),
        const SizedBox(height: AppSpacing.xxxl),
        Align(
          alignment: Alignment.centerLeft,
          child: SizedBox.square(
            dimension: 56,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(
                Icons.videocam_outlined,
                size: 28,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Semantics(
          header: true,
          child: Text('Camera access', style: theme.textTheme.headlineMedium),
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          liveRegion: true,
          child: Text(body, style: theme.textTheme.bodyLarge),
        ),
        const SizedBox(height: AppSpacing.xxl),
        action,
        if (onPhone) ...[
          const SizedBox(height: AppSpacing.sm),
          TextButton(onPressed: widget.onDone, child: const Text('Not now')),
        ],
      ],
    );
  }
}

/// Page position dots (decoration; the page title is read out instead).
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step ${current + 1} of $count',
      child: Row(
        children: [
          for (var i = 0; i < count; i++)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: SizedBox(
                width: i == current ? 20 : 8,
                height: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: i == current
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outline,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
