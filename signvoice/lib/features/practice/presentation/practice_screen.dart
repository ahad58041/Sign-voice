import 'dart:async';

import 'package:flutter/material.dart';

import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/services/settings_store.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/core/widgets/camera_scaffold.dart';
import 'package:signvoice/features/library/data/sign_demo_assets.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_demo_view.dart';
import 'package:signvoice/features/practice/domain/practice_round.dart';
import 'package:signvoice/features/recognition/presentation/recognition_session.dart';
import 'package:signvoice/features/settings/presentation/settings_screen.dart';
import 'package:signvoice/features/translate/presentation/widgets/live_camera_view.dart';
import 'package:signvoice/features/translate/presentation/widgets/recognition_message.dart';

/// Practice one sign (plan 14.12): a 3-2-1 countdown, then the user has
/// 10 seconds to sign it in front of the camera. Each attempt is saved in
/// `practice_attempts`; practice never writes to history.
class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key, required this.sign});

  final SignEntry sign;

  /// Pushes the practice screen for [sign].
  static Future<void> open(BuildContext context, SignEntry sign) {
    return Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => PracticeScreen(sign: sign)));
  }

  /// How often the countdown and the time left are redrawn.
  static const Duration tick = Duration(milliseconds: 100);

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen>
    with WidgetsBindingObserver {
  late AppServices _services;
  RecognitionSession? _session;
  StreamSubscription<RecognitionEvent>? _events;
  Timer? _timer;

  /// Time since the round started, advanced by the timer.
  Duration _elapsed = Duration.zero;
  PracticeRound? _round;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _services = AppScope.of(context);
    if (!_services.platform.supportsCamera) return;
    final settings = _services.settings;
    final session = RecognitionSession(
      source: _services.platform.createLandmarkSource(),
      classifier: _services.platform.createSignClassifier(),
      permissions: _services.platform.cameraPermissions,
      facing: settings.defaultCamera,
      leftHanded: settings.dominantHand == DominantHand.left,
      sensitivity: settings.sensitivity,
      diagnostics: SettingsScreen.showDeveloperTools,
    );
    _session = session;
    _events = session.events.listen(_onEvent);
    session.status.addListener(_onStatus);
    unawaited(session.start());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _session?.handleLifecycle(state);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    final session = _session;
    if (session != null) {
      session.status.removeListener(_onStatus);
      unawaited(_events?.cancel());
      unawaited(session.dispose());
    }
    super.dispose();
  }

  /// The first round starts once the camera is running.
  void _onStatus() {
    final status = _session?.status.value;
    final running =
        status == RecognitionStatus.warmingUp ||
        status == RecognitionStatus.running ||
        status == RecognitionStatus.noHands ||
        status == RecognitionStatus.noShoulders;
    if (running && _round == null) _startRound();
  }

  void _startRound() {
    _timer?.cancel();
    _elapsed = Duration.zero;
    setState(() => _round = PracticeRound(target: widget.sign.id));
    _timer = Timer.periodic(PracticeScreen.tick, (_) => _onTick());
  }

  void _onTick() {
    final round = _round;
    if (round == null || !mounted) return;
    _elapsed += PracticeScreen.tick;
    setState(() => round.update(_elapsed));
    if (round.finished) _finish(round);
  }

  void _onEvent(RecognitionEvent event) {
    final round = _round;
    if (round == null || round.finished || !mounted) return;
    setState(() => round.onSign(event.label, _elapsed));
    if (round.finished) _finish(round);
  }

  void _finish(PracticeRound round) {
    _timer?.cancel();
    final success = round.phase == PracticePhase.success;
    if (success && _services.settings.vibration) {
      unawaited(
        _services.platform.device.vibrate(const Duration(milliseconds: 80)),
      );
    }
    unawaited(
      _services.practice
          .add(
            signId: widget.sign.id,
            success: success,
            duration: round.duration,
          )
          .then<void>((_) {}, onError: (Object _) {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    if (session == null) {
      return CameraScaffold(
        body: SafeArea(
          child: RecognitionMessage(
            icon: Icons.smartphone_rounded,
            title: 'Practice needs the phone',
            message:
                'This preview has no camera or sign model. Install SignVoice '
                'on an Android phone to practise signs.',
            actionLabel: 'Back',
            onAction: () => Navigator.of(context).maybePop(),
          ),
        ),
      );
    }

    return CameraScaffold(
      body: Column(
        children: [
          Expanded(
            child: LiveCameraView(
              session: session,
              showOverlay: _services.settings.showOverlay,
            ),
          ),
          _RoundPanel(
            sign: widget.sign,
            round: _round,
            onRetry: _startRound,
            onDone: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}

/// The bottom panel: what to sign, the countdown, the time left and the
/// result.
class _RoundPanel extends StatelessWidget {
  const _RoundPanel({
    required this.sign,
    required this.round,
    required this.onRetry,
    required this.onDone,
  });

  final SignEntry sign;
  final PracticeRound? round;
  final VoidCallback onRetry;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final current = round;
    final looked = current?.lookedLike;
    final lookedSign = looked == null ? null : SignCatalogue.byId(looked);

    final (String title, String detail) = switch (current?.phase) {
      null => ('Sign "${sign.displayText}"', 'Starting the camera'),
      PracticePhase.countdown => (
        '${current!.countdownLeft}',
        'Get ready to sign "${sign.displayText}"',
      ),
      PracticePhase.listening => (
        'Sign "${sign.displayText}" now',
        lookedSign != null
            ? 'That looked like "${lookedSign.displayText}". '
                  '${current!.listeningSecondsLeft} s left.'
            : '${current!.listeningSecondsLeft} s left',
      ),
      PracticePhase.success => (
        'Recognised',
        'Well done: "${sign.displayText}" in '
            '${(current!.duration.inMilliseconds / 1000).toStringAsFixed(1)} s',
      ),
      PracticePhase.timeout => (
        'Not yet, try again',
        'Tip: ${sign.steps.first}',
      ),
    };
    final finished = current?.finished ?? false;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: current?.phase == PracticePhase.success
            ? AppColors.phraseHighlight
            : AppColors.inkRaised,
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
            AppSpacing.screen,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            title,
                            style: textTheme.headlineMedium?.copyWith(
                              color: AppColors.onDark,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          detail,
                          style: textTheme.bodyLarge?.copyWith(
                            color: AppColors.onDarkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // The sign to copy, except while the user is signing: then
                  // the camera has their full attention (and the CPU).
                  if (current?.phase != PracticePhase.listening) ...[
                    const SizedBox(width: AppSpacing.md),
                    _SignReminder(sign: sign),
                  ],
                ],
              ),
              if (finished) ...[
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onDone,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.onDark,
                          side: const BorderSide(color: AppColors.onDarkMuted),
                        ),
                        child: const Text('Done'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: FilledButton(
                        onPressed: onRetry,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.onDark,
                          foregroundColor: AppColors.ink,
                        ),
                        child: const Text('Try again'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Small looping 3D signer showing the sign to practise.
class _SignReminder extends StatelessWidget {
  const _SignReminder({required this.sign});

  final SignEntry sign;

  /// Wide enough to make out the handshape, small enough to leave the
  /// title room at large text sizes.
  static const double width = 104;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: FutureBuilder(
        future: SignDemoAssets.load(DefaultAssetBundle.of(context)),
        builder: (context, snapshot) {
          final demo = snapshot.data?[sign.id];
          if (demo == null) return const SizedBox.shrink();
          return SignDemoView(
            signId: sign.id,
            demo: demo,
            signName: sign.displayText,
            compact: true,
          );
        },
      ),
    );
  }
}
