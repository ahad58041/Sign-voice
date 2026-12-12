import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_info.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/services/service_factory.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/features/capture/domain/clip_record.dart';
import 'package:signvoice/features/capture/domain/spike_stats.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/recognition/data/landmark_source.dart';
import 'package:signvoice/features/recognition/domain/landmark_frame.dart';
import 'package:signvoice/features/recognition/domain/landmarker_settings.dart';
import 'package:signvoice/features/recognition/presentation/landmark_overlay.dart';

/// Debug-only screen for the technical spike (plan 10.3): live preview with
/// the landmark overlay, rate and timing figures, a TFLite probe and a
/// sample clip recorder. Reached from a hidden Settings entry that exists
/// only in debug builds or with `--dart-define=SIGNVOICE_CAPTURE=true`.
class LandmarkSpikeScreen extends StatefulWidget {
  const LandmarkSpikeScreen({super.key, required this.services});

  final ServiceFactory services;

  /// Pushes the screen.
  static Future<void> open(BuildContext context, ServiceFactory services) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LandmarkSpikeScreen(services: services),
      ),
    );
  }

  @override
  State<LandmarkSpikeScreen> createState() => _LandmarkSpikeScreenState();
}

class _LandmarkSpikeScreenState extends State<LandmarkSpikeScreen>
    with WidgetsBindingObserver {
  /// Length of one sample clip: rest, sign, rest (plan 11.1).
  static const Duration clipLength = Duration(seconds: 4);

  /// Spike clips are never trained on (plan 4.3 session ids).
  static const String spikeSession = 'x01';

  /// Default model rate until Gate 1 decides F (plan 4.2).
  static const int defaultFps = 15;

  late final LandmarkSource _source = widget.services.createLandmarkSource();
  StreamSubscription<LandmarkFrame>? _frameSub;
  StreamSubscription<FrameTiming>? _timingSub;

  CameraFacing _facing = CameraFacing.front;
  LandmarkerSettings _settings = const LandmarkerSettings();
  bool _running = false;
  bool _busy = false;
  String? _error;

  LandmarkFrame? _lastFrame;
  SpikeStats _stats = SpikeStats();
  DateTime _statsStarted = DateTime.now();

  String _sign = 'none';
  String _signer = 'S01';
  List<LandmarkFrame>? _recording;
  String? _log;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _frameSub = _source.frames.listen(
      _onFrame,
      onError: (Object e) => setState(() => _error = e.toString()),
    );
    _timingSub = _source.timings.listen(_onTiming);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_frameSub?.cancel());
    unawaited(_timingSub?.cancel());
    unawaited(_source.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Release the camera when the app leaves the screen (plan 13.4). The
    // spike does not restart by itself; tap Start again.
    if (state == AppLifecycleState.paused && _running) {
      unawaited(_stop());
    }
  }

  void _onFrame(LandmarkFrame frame) {
    _recording?.add(frame);
    setState(() => _lastFrame = frame);
  }

  void _onTiming(FrameTiming timing) {
    final frame = _lastFrame;
    _stats.add(
      tMs: timing.tMs,
      nativeMs: timing.nativeMs,
      roundTripMs: timing.roundTripMs,
      stageMs: timing.stageMs,
      dropped: timing.droppedSinceLast,
      handCount: frame?.hands.length ?? 0,
      hasPose: frame?.pose != null,
    );
  }

  Future<void> _start() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _source.start(_facing, _settings);
      _resetStats();
      _running = true;
    } on Exception catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    setState(() => _busy = true);
    await _source.stop();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _running = false;
      _lastFrame = null;
    });
  }

  void _resetStats() {
    _stats = SpikeStats();
    _statsStarted = DateTime.now();
  }

  Future<void> _saveMeasurements() async {
    final now = DateTime.now();
    final json = {
      'started': _statsStarted.toIso8601String(),
      'saved': now.toIso8601String(),
      'camera': _facing.name,
      'landmarker': _settings.toJson(),
      'build': const bool.fromEnvironment('dart.vm.product')
          ? 'release'
          : const bool.fromEnvironment('dart.vm.profile')
          ? 'profile'
          : 'debug',
      ..._stats.toJson(),
    };
    final name =
        'spike_${_facing.name}_${_settings.resolution.wireName}_'
        '${_settings.delegate.wireName}_${now.millisecondsSinceEpoch}.json';
    await _report(
      () => widget.services.captureStorage.writeFile(
        'measurements',
        name,
        const JsonEncoder.withIndent('  ').convert(json),
      ),
      (path) => 'Saved $path',
    );
  }

  Future<void> _runProbe() =>
      _report(widget.services.classifierProbe.run, (s) => 'TFLite: $s');

  Future<void> _recordClip() async {
    if (_recording != null || !_running) return;
    setState(() => _recording = []);
    final recordedAt = DateTime.now();
    await Future<void>.delayed(clipLength);
    final frames = _recording ?? [];
    setState(() => _recording = null);
    if (frames.isEmpty) {
      setState(() => _log = 'No frames recorded');
      return;
    }
    final device = await widget.services.deviceModel();
    final clip = ClipRecord(
      sign: _sign,
      signer: _signer,
      session: spikeSession,
      camera: _facing,
      targetFps: defaultFps,
      device: device,
      appVersion: AppInfo.version,
      dominantHand: 'right',
      landmarker: _settings,
      recordedAt: recordedAt,
      frames: frames,
    );
    await _report(
      () => widget.services.captureStorage.appendClip(
        clip.fileName,
        clip.toJsonLine(),
      ),
      (path) => 'Clip "$_sign", ${frames.length} frames, saved to $path',
    );
  }

  Future<void> _report<T>(
    Future<T> Function() action,
    String Function(T) message,
  ) async {
    try {
      final result = await action();
      if (mounted) setState(() => _log = message(result));
    } on Object catch (e) {
      if (mounted) setState(() => _log = 'Failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final frame = _lastFrame;
    final aspect = frame == null ? 3 / 4 : frame.imageWidth / frame.imageHeight;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Landmark spike')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: ColoredBox(
                color: AppColors.ink,
                child: Center(
                  child: AspectRatio(
                    aspectRatio: aspect,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _source.buildPreview(),
                        LandmarkOverlay(
                          frame: frame,
                          mirrored: _source.previewMirrored,
                        ),
                        if (_recording != null)
                          const Positioned(
                            top: AppSpacing.md,
                            right: AppSpacing.md,
                            child: _RecordingBadge(),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(_frameSummary(frame), style: textTheme.bodyMedium),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _error!,
                style: textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            _Controls(
              enabled: !_running && !_busy,
              facing: _facing,
              settings: _settings,
              onFacing: (f) => setState(() => _facing = f),
              onSettings: (s) => setState(() => _settings = s),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: _busy ? null : (_running ? _stop : _start),
              child: Text(_running ? 'Stop camera' : 'Start camera'),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('Measurements', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(_statsSummary(), style: textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                OutlinedButton(
                  onPressed: () => setState(_resetStats),
                  child: const Text('Reset'),
                ),
                OutlinedButton(
                  onPressed: _saveMeasurements,
                  child: const Text('Save to file'),
                ),
                OutlinedButton(
                  onPressed: _runProbe,
                  child: const Text('TFLite probe'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Sample clip (session $spikeSession)',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _sign,
                    decoration: const InputDecoration(labelText: 'Sign'),
                    items: [
                      const DropdownMenuItem(
                        value: 'none',
                        child: Text('none'),
                      ),
                      for (final sign in SignCatalogue.all)
                        DropdownMenuItem(
                          value: sign.id,
                          child: Text(sign.displayText),
                        ),
                    ],
                    onChanged: (v) => setState(() => _sign = v ?? 'none'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _signer,
                    decoration: const InputDecoration(labelText: 'Signer'),
                    items: const [
                      DropdownMenuItem(value: 'S01', child: Text('S01 Mateen')),
                      DropdownMenuItem(value: 'S02', child: Text('S02 Ahad')),
                    ],
                    onChanged: (v) => setState(() => _signer = v ?? 'S01'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.tonal(
              onPressed: _running && _recording == null ? _recordClip : null,
              child: Text(
                _recording == null ? 'Record 4 s clip' : 'Recording...',
              ),
            ),
            if (_log != null) ...[
              const SizedBox(height: AppSpacing.md),
              SelectableText(_log!, style: textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }

  String _frameSummary(LandmarkFrame? frame) {
    if (frame == null) return _running ? 'Waiting for frames' : 'Camera off';
    final hands = frame.hands.isEmpty
        ? 'no hands'
        : frame.hands
              .map(
                (h) =>
                    '${h.side == HandSide.personRight ? 'right' : 'left'} '
                    '${h.score.toStringAsFixed(2)}',
              )
              .join(', ');
    return 'Image ${frame.imageWidth} x ${frame.imageHeight}, $hands, '
        'pose ${frame.pose == null ? 'not this frame' : 'yes'}';
  }

  String _statsSummary() {
    String fmt(double? v, [int digits = 1]) =>
        v == null ? '-' : v.toStringAsFixed(digits);
    final s = _stats;
    final counts = s.handCounts;
    return 'Now ${s.lastFps ?? '-'} fps. Over ${s.seconds} s: '
        'median ${fmt(s.medianFps)} fps, 10th pct ${fmt(s.p10Fps)} fps.\n'
        'Kotlin median ${fmt(s.medianNativeMs)} ms, 90th pct '
        '${fmt(s.p90NativeMs)} ms; round trip ${fmt(s.medianRoundTripMs)} ms.\n'
        'Stages: convert ${fmt(s.medianStageMs[0])}, hands '
        '${fmt(s.medianStageMs[1])}, pose ${fmt(s.medianStageMs[2])} ms.\n'
        'Frames ${s.frames}, dropped ${s.dropped}. Hands 0/1/2: '
        '${counts[0]}/${counts[1]}/${counts[2]}. Pose frames ${s.poseFrames}.';
  }
}

/// Camera, resolution and delegate pickers; locked while the camera runs.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.enabled,
    required this.facing,
    required this.settings,
    required this.onFacing,
    required this.onSettings,
  });

  final bool enabled;
  final CameraFacing facing;
  final LandmarkerSettings settings;
  final ValueChanged<CameraFacing> onFacing;
  final ValueChanged<LandmarkerSettings> onSettings;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<CameraFacing>(
          segments: const [
            ButtonSegment(value: CameraFacing.front, label: Text('Front')),
            ButtonSegment(value: CameraFacing.back, label: Text('Back')),
          ],
          selected: {facing},
          onSelectionChanged: enabled ? (s) => onFacing(s.first) : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        SegmentedButton<CameraResolution>(
          segments: const [
            ButtonSegment(value: CameraResolution.low, label: Text('Low')),
            ButtonSegment(
              value: CameraResolution.medium,
              label: Text('Medium'),
            ),
          ],
          selected: {settings.resolution},
          onSelectionChanged: enabled
              ? (s) => onSettings(settings.copyWith(resolution: s.first))
              : null,
        ),
        const SizedBox(height: AppSpacing.sm),
        SegmentedButton<LandmarkerDelegate>(
          segments: const [
            ButtonSegment(value: LandmarkerDelegate.cpu, label: Text('CPU')),
            ButtonSegment(value: LandmarkerDelegate.gpu, label: Text('GPU')),
          ],
          selected: {settings.delegate},
          onSelectionChanged: enabled
              ? (s) => onSettings(settings.copyWith(delegate: s.first))
              : null,
        ),
      ],
    );
  }
}

/// Small "Recording" pill shown over the preview while a clip records.
class _RecordingBadge extends StatelessWidget {
  const _RecordingBadge();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.live,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          'Recording',
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: AppColors.onDark),
        ),
      ),
    );
  }
}
