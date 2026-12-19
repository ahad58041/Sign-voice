import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/features/library/data/sign_demo_assets.dart';
import 'package:signvoice/features/library/domain/sign_demo.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_clip_player.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_turn_frames.dart';

/// The 3D signer performing a sign, looped with a short pause at each end.
///
/// The clips are pre-rendered from a real signer's recording, from
/// [SignDemoAssets.views] angles round her (see `tools/avatar/`). Drag
/// sideways to turn her all the way round: while dragging she holds the
/// sign's clearest pose, and on release she carries on signing from that
/// side. The Turn button does the same a quarter at a time, and a double tap
/// faces her again. The other control under the picture pauses her or plays
/// at slow or normal speed. Starts paused on the clearest frame when the system asks for
/// reduced motion.
class SignDemoView extends StatefulWidget {
  const SignDemoView({
    super.key,
    required this.signId,
    required this.demo,
    required this.signName,
    this.compact = false,
    this.aspectRatio = 1,
  });

  /// Catalogue id, which names the clip assets.
  final String signId;

  /// The recording the clips were rendered from: frame rate and key frame.
  final SignDemo demo;

  /// Used in the screen reader description, for example "Hello".
  final String signName;

  /// Small looping front view without controls, for the practice screen.
  final bool compact;

  /// Width over height of the full view. The clip is square: above 1 its
  /// lower edge is cut off, never the head or the hands.
  final double aspectRatio;

  /// Views turned by one press of Turn: a quarter of the way round.
  static const int viewsPerPress = 3;

  /// Slow is the default: the recorded signs last under a second.
  static const double slowSpeed = 0.5;
  static const double normalSpeed = 1;

  /// Views turned per stage width dragged: a full turn takes about one and
  /// a half widths, so a small drag gives a small turn.
  static const double viewsPerWidth = 8;

  @override
  State<SignDemoView> createState() => _SignDemoViewState();
}

class _SignDemoViewState extends State<SignDemoView> {
  bool? _playing;
  double _speed = SignDemoView.slowSpeed;

  /// Where the signer faces, in views (0 is the front); fractional while
  /// dragging.
  double _angle = 0;
  bool _dragging = false;

  /// Set once she has been turned: the clip then starts from the pose the
  /// user was looking at instead of from the beginning.
  bool _resumeFromKey = false;

  SignTurnFrames? _turn;

  int get _views => SignDemoAssets.views;
  int get _view => _angle.round() % _views;
  int get _keyFrame =>
      widget.demo.keyFrameIndex * SignDemoAssets.clipFramesPerRecorded;

  @override
  void initState() {
    super.initState();
    if (!widget.compact) unawaited(_loadTurn());
  }

  Future<void> _loadTurn() async {
    try {
      final turn = await SignTurnFrames.load(
        DefaultAssetBundle.of(context),
        SignDemoAssets.turn(widget.signId),
      );
      if (!mounted) {
        turn.dispose();
        return;
      }
      setState(() => _turn = turn);
    } on Object catch (error) {
      // Turning then shows nothing while dragging; the clip still plays.
      debugPrint('Sign turn frames for ${widget.signId}: $error');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _playing ??= !MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _turn?.dispose();
    super.dispose();
  }

  void _turnBy(double views) => setState(() => _angle += views);

  void _faceFront() => setState(() {
    _angle = 0;
    _resumeFromKey = true;
  });

  void _turnQuarter() => setState(() {
    _angle += SignDemoView.viewsPerPress;
    _resumeFromKey = true;
  });

  void _setPlayback(_Playback choice) => setState(() {
    _playing = choice != _Playback.pause;
    if (choice == _Playback.slow) _speed = SignDemoView.slowSpeed;
    if (choice == _Playback.normal) _speed = SignDemoView.normalSpeed;
  });

  ui.Image? _turnFrame() => _turn?.frames[_view % _turn!.frames.length];

  @override
  Widget build(BuildContext context) {
    final playing = _playing ?? true;
    final radius = BorderRadius.circular(
      widget.compact ? AppRadius.md : AppRadius.lg,
    );
    final turnImage = RawImage(
      image: _turnFrame(),
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      filterQuality: FilterQuality.medium,
    );

    Widget picture = _dragging
        ? turnImage
        : SignClipPlayer(
            // A new view is a new clip: start it fresh.
            key: ValueKey(_view),
            asset: SignDemoAssets.clip(widget.signId, view: _view),
            fps: widget.demo.fps * SignDemoAssets.clipFramesPerRecorded,
            speed: _speed,
            playing: playing,
            stillFrame: _keyFrame,
            startFrame: _resumeFromKey ? _keyFrame : 0,
            placeholder: turnImage,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          );
    if (widget.compact) {
      // The small version zooms in on the head and hands.
      picture = Transform.scale(
        scale: 1.4,
        alignment: const Alignment(0, -0.7),
        child: picture,
      );
    }

    final stage = Semantics(
      label:
          '3D signer making the sign ${widget.signName}, moving like a real '
          "signer's recording.",
      image: true,
      child: AspectRatio(
        aspectRatio: widget.compact ? 0.9 : widget.aspectRatio,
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
            child: SizedBox.expand(child: picture),
          ),
        ),
      ),
    );
    if (widget.compact) return stage;

    final turnable = LayoutBuilder(
      builder: (context, constraints) => GestureDetector(
        onHorizontalDragStart: (_) => setState(() => _dragging = true),
        // Dragging right turns her to the viewer's right.
        onHorizontalDragUpdate: (d) => _turnBy(
          -d.delta.dx / constraints.maxWidth * SignDemoView.viewsPerWidth,
        ),
        onHorizontalDragEnd: (_) => setState(() {
          _angle = _angle.roundToDouble();
          _dragging = false;
          _resumeFromKey = true;
        }),
        onDoubleTap: _faceFront,
        child: stage,
      ),
    );

    // Controls sit under the picture so they never cover the hands.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        turnable,
        const SizedBox(height: AppSpacing.sm),
        // The words grow only a little, so the buttons stay on one or two
        // rows at large text sizes.
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _PlaybackToggle(
                value: !playing
                    ? _Playback.pause
                    : _speed == SignDemoView.slowSpeed
                    ? _Playback.slow
                    : _Playback.normal,
                onChanged: _setPlayback,
              ),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  shape: const StadiumBorder(),
                  textStyle: Theme.of(context).textTheme.labelLarge,
                ),
                onPressed: _turnQuarter,
                icon: const Icon(Icons.threesixty_rounded),
                label: const Text('Turn'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _Playback {
  pause('Pause'),
  slow('Slow'),
  normal('Normal');

  const _Playback(this.label);

  final String label;
}

/// "Pause", "Slow" and "Normal" as one pill, the active one filled.
class _PlaybackToggle extends StatelessWidget {
  const _PlaybackToggle({required this.value, required this.onChanged});

  final _Playback value;
  final ValueChanged<_Playback> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SegmentedButton<_Playback>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        backgroundColor: theme.colorScheme.surface,
        selectedBackgroundColor: theme.colorScheme.primary,
        selectedForegroundColor: theme.colorScheme.onPrimary,
        minimumSize: const Size(0, 48),
        visualDensity: VisualDensity.standard,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        textStyle: theme.textTheme.labelLarge,
      ),
      segments: [
        for (final choice in _Playback.values)
          ButtonSegment(
            value: choice,
            label: Text(choice.label, softWrap: false),
          ),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}
