import 'dart:async';

import 'package:flutter/material.dart';
import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/services/settings_store.dart';
import 'package:signvoice/core/services/tts_service.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/core/widgets/camera_scaffold.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/recognition/presentation/recognition_session.dart';
import 'package:signvoice/features/settings/presentation/settings_screen.dart';
import 'package:signvoice/features/translate/presentation/widgets/live_camera_view.dart';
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
      diagnostics: SettingsScreen.showDeveloperTools,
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

    return CameraScaffold(
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          final sign = _sign;
          return Column(
            children: [
              Expanded(
                child: LiveCameraView(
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
            color: AppColors.accentOnDark,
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
              style: TextButton.styleFrom(
                foregroundColor: AppColors.accentOnDark,
              ),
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
    return CameraScaffold(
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
