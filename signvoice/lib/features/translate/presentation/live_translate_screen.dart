import 'dart:async';

import 'package:flutter/material.dart';
import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/services/settings_store.dart';
import 'package:signvoice/core/services/tts_service.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/recognition/domain/landmarker_settings.dart';
import 'package:signvoice/features/recognition/presentation/landmark_overlay.dart';
import 'package:signvoice/features/recognition/presentation/recognition_session.dart';
import 'package:signvoice/features/translate/presentation/widgets/phrase_bar.dart';
import 'package:signvoice/features/translate/presentation/widgets/recognition_message.dart';

/// Live translation (plan 14.4): the camera, the landmark overlay, status
/// hints and the phrase bar.
///
/// A full-screen pushed route, never a tab (plan 13.4): the camera and the
/// model run only while this route is open. Options live in a bottom sheet
/// on the same route, so the camera is never left running under another
/// page.
class LiveTranslateScreen extends StatefulWidget {
  const LiveTranslateScreen({super.key});

  /// Pushes the live screen.
  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const LiveTranslateScreen()),
    );
  }

  /// Vibration on each phrase (plan 14.4).
  static const Duration vibration = Duration(milliseconds: 80);

  @override
  State<LiveTranslateScreen> createState() => _LiveTranslateScreenState();
}

class _LiveTranslateScreenState extends State<LiveTranslateScreen>
    with WidgetsBindingObserver {
  late AppServices _services;
  RecognitionSession? _session;
  StreamSubscription<RecognitionEvent>? _events;
  Timer? _highlightTimer;
  bool _started = false;

  SignEntry? _sign;
  double? _confidence;
  bool _highlighted = false;
  bool _screenKeptOn = false;
  TtsReadiness _tts = TtsReadiness.ready;
  bool _volumeOff = false;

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
    );
    _session = session;
    _events = session.events.listen(_onEvent);
    session.status.addListener(_onStatus);
    unawaited(session.start());
    unawaited(_checkSpeech());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _session?.handleLifecycle(state);
    if (state == AppLifecycleState.resumed) unawaited(_checkSpeech());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _highlightTimer?.cancel();
    final session = _session;
    if (session != null) {
      session.status.removeListener(_onStatus);
      unawaited(_events?.cancel());
      unawaited(session.dispose());
    }
    if (_screenKeptOn) {
      unawaited(_services.platform.device.setKeepScreenOn(false));
    }
    unawaited(_services.tts.stop());
    super.dispose();
  }

  /// The voice and the media volume, checked on open and on return.
  Future<void> _checkSpeech() async {
    final tts = await _services.tts.check();
    final volume = await _services.platform.device.mediaVolume();
    if (!mounted) return;
    setState(() {
      _tts = tts;
      _volumeOff = volume != null && volume == 0;
    });
  }

  /// Keeps the screen on only while recognition runs (plan 13.4).
  void _onStatus() {
    final live = switch (_session?.status.value) {
      RecognitionStatus.warmingUp ||
      RecognitionStatus.running ||
      RecognitionStatus.noHands ||
      RecognitionStatus.noShoulders => true,
      _ => false,
    };
    if (live == _screenKeptOn) return;
    _screenKeptOn = live;
    unawaited(_services.platform.device.setKeepScreenOn(live));
  }

  void _onEvent(RecognitionEvent event) {
    final sign = SignCatalogue.byId(event.label);
    if (sign == null || !mounted) return;
    final settings = _services.settings;
    setState(() {
      _sign = sign;
      _confidence = event.confidence;
      _highlighted = true;
    });
    _highlightTimer?.cancel();
    _highlightTimer = Timer(PhraseBar.highlightTime, () {
      if (mounted) setState(() => _highlighted = false);
    });
    if (settings.autoSpeak) _speak(sign);
    if (settings.vibration) {
      unawaited(
        _services.platform.device.vibrate(LiveTranslateScreen.vibration),
      );
    }
    if (settings.saveHistory) {
      unawaited(
        _services.history
            .add(
              signId: sign.id,
              phrase: sign.displayText,
              confidence: event.confidence,
              at: event.at,
            )
            .then<void>((_) {}, onError: (Object _) => _historyFailed()),
      );
    }
  }

  void _historyFailed() {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'This phrase could not be saved to history. Translation still '
            'works.',
          ),
        ),
      );
  }

  void _speak(SignEntry sign) {
    final settings = _services.settings;
    unawaited(
      _services.tts.speak(
        sign.spokenText,
        rate: settings.ttsRate,
        pitch: settings.ttsPitch,
      ),
    );
  }

  void _toggleSpeech() {
    final settings = _services.settings;
    settings.autoSpeak = !settings.autoSpeak;
    if (!settings.autoSpeak) unawaited(_services.tts.stop());
  }

  Future<void> _showOptions() {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => _OptionsSheet(settings: _services.settings),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    if (session == null) return const _NeedsPhone();
    final settings = _services.settings;

    return Scaffold(
      backgroundColor: AppColors.ink,
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          final sign = _sign;
          return Column(
            children: [
              Expanded(
                child: _CameraArea(
                  session: session,
                  showOverlay: settings.showOverlay,
                  onOptions: _showOptions,
                ),
              ),
              PhraseBar(
                phrase: sign?.displayText,
                confidence: _confidence,
                highlighted: _highlighted,
                speaking: settings.autoSpeak,
                onReplay: sign == null ? null : () => _speak(sign),
                onToggleSpeech: _toggleSpeech,
                notice: _notice(settings),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget? _notice(SettingsStore settings) {
    if (!settings.autoSpeak) return null;
    if (_tts == TtsReadiness.languageMissing) {
      return _Notice(
        text: 'No English voice is installed, so phrases are not spoken.',
        actionLabel: 'Install voice',
        onAction: () => unawaited(_services.platform.device.openTtsSettings()),
      );
    }
    if (_tts == TtsReadiness.unavailable) {
      return const _Notice(
        text: 'This phone has no text-to-speech engine. Phrases show here.',
      );
    }
    if (_volumeOff) {
      return const _Notice(
        text: 'Media volume is off. Turn it up so others can hear.',
      );
    }
    return null;
  }
}

/// The preview with the overlay, the top controls and the status layer.
class _CameraArea extends StatelessWidget {
  const _CameraArea({
    required this.session,
    required this.showOverlay,
    required this.onOptions,
  });

  final RecognitionSession session;
  final bool showOverlay;
  final VoidCallback onOptions;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ValueListenableBuilder(
          valueListenable: session.frame,
          builder: (context, frame, _) {
            final aspect = frame == null
                ? 3 / 4
                : frame.imageWidth / frame.imageHeight;
            return Center(
              child: AspectRatio(
                aspectRatio: aspect,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ExcludeSemantics(child: session.source.buildPreview()),
                    if (showOverlay)
                      LandmarkOverlay(
                        frame: frame,
                        mirrored: session.source.previewMirrored,
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        ListenableBuilder(
          listenable: Listenable.merge([session.status, session.slow]),
          builder: (context, _) => _StatusLayer(session: session),
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: [
                _RoundButton(
                  tooltip: 'Close',
                  icon: Icons.close_rounded,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: AppSpacing.sm),
                ValueListenableBuilder(
                  valueListenable: session.status,
                  builder: (context, status, _) =>
                      _LiveIndicator(visible: _isLive(status)),
                ),
                const Spacer(),
                _RoundButton(
                  tooltip: session.facing == CameraFacing.front
                      ? 'Use the back camera'
                      : 'Use the front camera',
                  icon: Icons.cameraswitch_outlined,
                  onPressed: () => unawaited(session.switchCamera()),
                ),
                const SizedBox(width: AppSpacing.sm),
                _RoundButton(
                  tooltip: 'Options',
                  icon: Icons.tune_rounded,
                  onPressed: onOptions,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

bool _isLive(RecognitionStatus status) => switch (status) {
  RecognitionStatus.warmingUp ||
  RecognitionStatus.running ||
  RecognitionStatus.noHands ||
  RecognitionStatus.noShoulders => true,
  _ => false,
};

/// Loading, paused and error messages, or a hint while running.
class _StatusLayer extends StatelessWidget {
  const _StatusLayer({required this.session});

  final RecognitionSession session;

  @override
  Widget build(BuildContext context) {
    final permissions = AppScope.of(context).platform.cameraPermissions;
    final status = session.status.value;
    switch (status) {
      case RecognitionStatus.loading:
        return const _Scrim(
          child: RecognitionMessage(
            busy: true,
            icon: Icons.videocam_outlined,
            title: 'Starting the camera',
            message: 'Loading hand tracking and the sign model.',
          ),
        );
      case RecognitionStatus.paused:
        return _Scrim(
          child: RecognitionMessage(
            icon: Icons.pause_rounded,
            title: 'Paused',
            message: 'The camera is off while SignVoice is in the background.',
            actionLabel: 'Resume',
            onAction: () => unawaited(session.start(ask: false)),
          ),
        );
      case RecognitionStatus.error:
        return _Scrim(child: _errorMessage(permissions.openSettings));
      case RecognitionStatus.warmingUp:
        return const _Hint(text: 'Getting ready');
      case RecognitionStatus.noShoulders:
        return const _Hint(
          text: 'Step back so your head and shoulders are in view',
        );
      case RecognitionStatus.noHands:
        return const _Hint(text: 'Sign with your hands in view');
      case RecognitionStatus.running:
        if (session.slow.value) {
          return const _Hint(text: 'Phone is warm, results may be slower');
        }
        return const SizedBox.shrink();
    }
  }

  Widget _errorMessage(Future<void> Function() openSettings) {
    final error = session.error;
    final detail = error?.detail ?? '';
    void retry() => unawaited(session.start());
    return switch (error?.kind) {
      RecognitionErrorKind.permissionDenied => RecognitionMessage(
        icon: Icons.no_photography_outlined,
        title: 'Camera access is needed',
        message:
            'SignVoice reads signs from the camera. Frames are processed on '
            'this phone and never saved or uploaded.',
        actionLabel: 'Allow camera',
        onAction: retry,
      ),
      RecognitionErrorKind.permissionPermanentlyDenied => RecognitionMessage(
        icon: Icons.no_photography_outlined,
        title: 'Camera access is off',
        message:
            'Turn on the camera permission for SignVoice in the app settings, '
            'then come back.',
        actionLabel: 'Open settings',
        onAction: () => unawaited(openSettings()),
      ),
      RecognitionErrorKind.permissionRestricted => const RecognitionMessage(
        icon: Icons.block_rounded,
        title: 'The camera is blocked',
        message:
            'A device policy or parental control blocks the camera on this '
            'phone.',
      ),
      RecognitionErrorKind.cameraUnavailable => RecognitionMessage(
        icon: Icons.videocam_off_outlined,
        title: 'The camera is busy',
        message:
            'Another app may be using the camera. Close it, then try again.',
        actionLabel: 'Try again',
        onAction: retry,
      ),
      RecognitionErrorKind.landmarkerFailed => RecognitionMessage(
        icon: Icons.back_hand_outlined,
        title: 'Hand tracking could not start',
        message: _withDetail(
          'Try again. If it keeps failing, restart the phone.',
          detail,
        ),
        actionLabel: 'Try again',
        onAction: retry,
      ),
      RecognitionErrorKind.modelInvalid => RecognitionMessage(
        icon: Icons.report_outlined,
        title: 'The sign model could not be loaded',
        message: _withDetail('Install the latest SignVoice build.', detail),
      ),
      RecognitionErrorKind.processingFailed || null => RecognitionMessage(
        icon: Icons.report_outlined,
        title: 'Recognition stopped',
        message: _withDetail('Reading the camera failed. Try again.', detail),
        actionLabel: 'Try again',
        onAction: retry,
      ),
    };
  }

  static String _withDetail(String text, String detail) =>
      detail.isEmpty ? text : '$text\n\nDetails: $detail';
}

/// Darkens the preview behind a message.
class _Scrim extends StatelessWidget {
  const _Scrim({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.ink.withValues(alpha: 0.88),
      child: child,
    );
  }
}

/// A short hint at the bottom of the camera area.
class _Hint extends StatelessWidget {
  const _Hint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Semantics(
          liveRegion: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.ink.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: AppColors.onDark),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Live": the camera is processing. Nothing is recorded, so it is not a
/// recording badge (plan 14.4).
class _LiveIndicator extends StatelessWidget {
  const _LiveIndicator({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs + 2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox.square(
              dimension: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.live,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Live',
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: AppColors.onDark),
            ),
          ],
        ),
      ),
    );
  }
}

/// A round icon button that stays readable on any preview.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.ink.withValues(alpha: 0.9),
        foregroundColor: AppColors.onDark,
        minimumSize: const Size.square(48),
      ),
      icon: Icon(icon),
    );
  }
}

/// A one-line hint above the phrase, with an optional action.
class _Notice extends StatelessWidget {
  const _Notice({required this.text, this.actionLabel, this.onAction});

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppColors.mintSoft,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.onDarkMuted),
            ),
          ),
          if (label != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(foregroundColor: AppColors.mintSoft),
              child: Text(label),
            ),
        ],
      ),
    );
  }
}

/// Live options on the same route (plan 13.4).
class _OptionsSheet extends StatelessWidget {
  const _OptionsSheet({required this.settings});

  final SettingsStore settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              secondary: const Icon(Icons.record_voice_over_outlined),
              title: const Text('Speak phrases'),
              value: settings.autoSpeak,
              onChanged: (v) => settings.autoSpeak = v,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.vibration_rounded),
              title: const Text('Vibrate on each phrase'),
              value: settings.vibration,
              onChanged: (v) => settings.vibration = v,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.back_hand_outlined),
              title: const Text('Show tracking points'),
              value: settings.showOverlay,
              onChanged: (v) => settings.showOverlay = v,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.history_rounded),
              title: const Text('Save to history'),
              value: settings.saveHistory,
              onChanged: (v) => settings.saveHistory = v,
            ),
          ],
        ),
      ),
    );
  }
}

/// The browser preview has no camera or sign model (plan 16.4).
class _NeedsPhone extends StatelessWidget {
  const _NeedsPhone();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: Stack(
          children: [
            RecognitionMessage(
              icon: Icons.smartphone_rounded,
              title: 'Live translation needs the phone',
              message:
                  'This preview has no camera or sign model. Install SignVoice '
                  'on an Android phone to translate signs.',
              actionLabel: 'Back',
              onAction: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    );
  }
}
