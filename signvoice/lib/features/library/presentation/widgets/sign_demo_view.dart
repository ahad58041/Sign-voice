import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/features/library/domain/sign_demo.dart';
import 'package:signvoice/features/library/presentation/widgets/avatar_painter.dart';

/// The 3D signer performing a sign, looped with a short pause at each end.
///
/// Drag sideways to turn the signer; double-tap or the turn button faces
/// them again. The controls under the picture play or pause and switch
/// between slow and normal speed. Starts paused on the clearest frame when
/// the system asks for reduced motion.
class SignDemoView extends StatefulWidget {
  const SignDemoView({
    super.key,
    required this.demo,
    required this.signName,
    this.compact = false,
  });

  final SignDemo demo;

  /// Used in the screen reader description, for example "Hello".
  final String signName;

  /// Small looping version without controls, for the practice screen.
  final bool compact;

  /// Slow is the default: the recorded signs last under a second.
  static const double slowSpeed = 0.5;
  static const double normalSpeed = 1;
  static const Duration holdStart = Duration(milliseconds: 400);
  static const Duration holdEnd = Duration(milliseconds: 900);

  /// How far the signer can be turned each way (radians, about 75 degrees).
  static const double maxYaw = 1.3;

  @override
  State<SignDemoView> createState() => _SignDemoViewState();
}

class _SignDemoViewState extends State<SignDemoView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;
  double _speed = SignDemoView.slowSpeed;
  double _yaw = AvatarPainter.defaultYaw;

  Duration get _movement => widget.demo.duration * (1 / _speed);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _cycle());
  }

  Duration _cycle() =>
      SignDemoView.holdStart + _movement + SignDemoView.holdEnd;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = _keyFrameValue();
    } else {
      _play();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _play() {
    // The ticker future only completes when stopped; nothing to wait for.
    _controller.repeat().ignore();
  }

  void _toggle() {
    setState(() {
      if (_controller.isAnimating) {
        _controller.stop();
      } else {
        _play();
      }
    });
  }

  void _setSpeed(double speed) {
    final playing = _controller.isAnimating;
    final value = _controller.value;
    setState(() {
      _speed = speed;
      _controller.duration = _cycle();
      _controller.value = value;
    });
    if (playing) _play();
  }

  double _keyFrameValue() {
    final index = widget.demo.frames.indexOf(widget.demo.keyFrame);
    final at =
        SignDemoView.holdStart +
        _movement * (index / (widget.demo.frames.length - 1));
    return at.inMicroseconds / _controller.duration!.inMicroseconds;
  }

  /// Position in the clip, in frames, for the controller's current value.
  double _framePosition() {
    final total = _controller.duration!.inMicroseconds;
    final elapsed =
        _controller.value * total - SignDemoView.holdStart.inMicroseconds;
    final t = (elapsed / _movement.inMicroseconds).clamp(0.0, 1.0);
    return t * (widget.demo.frames.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    final playing = _controller.isAnimating;
    final radius = BorderRadius.circular(
      widget.compact ? AppRadius.md : AppRadius.lg,
    );

    final stage = Semantics(
      label:
          '3D signer making the sign ${widget.signName}, moving like a real '
          "signer's recording.",
      image: true,
      child: AspectRatio(
        aspectRatio: widget.compact ? 0.9 : 1,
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
            child: GestureDetector(
              onHorizontalDragUpdate: (d) => setState(() {
                _yaw = (_yaw + d.delta.dx * 0.012).clamp(
                  -SignDemoView.maxYaw,
                  SignDemoView.maxYaw,
                );
              }),
              onDoubleTap: () =>
                  setState(() => _yaw = AvatarPainter.defaultYaw),
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => CustomPaint(
                    painter: AvatarPainter(
                      frame: _frameAt(_framePosition()),
                      yaw: _yaw,
                      view: widget.compact
                          ? AvatarPainter.closeView
                          : AvatarPainter.fullView,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (widget.compact) return stage;

    // Controls sit under the picture so they never cover the hands.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        stage,
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            _SpeedToggle(
              slow: _speed == SignDemoView.slowSpeed,
              onChanged: (slow) => _setSpeed(
                slow ? SignDemoView.slowSpeed : SignDemoView.normalSpeed,
              ),
            ),
            const Spacer(),
            IconButton.filledTonal(
              tooltip: 'Face the signer',
              icon: const Icon(Icons.threesixty_rounded),
              onPressed: _yaw == AvatarPainter.defaultYaw
                  ? null
                  : () => setState(() => _yaw = AvatarPainter.defaultYaw),
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton.filled(
              tooltip: playing ? 'Pause the signer' : 'Play the signer',
              icon: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
              onPressed: _toggle,
            ),
          ],
        ),
      ],
    );
  }

  SignDemoFrame _frameAt(double position) {
    final frames = widget.demo.frames;
    final i = position.floor().clamp(0, frames.length - 1);
    final j = (i + 1).clamp(0, frames.length - 1);
    return _lerpFrame(frames[i], frames[j], position - i);
  }
}

/// "Slow" and "Normal" as one pill, the active speed filled.
class _SpeedToggle extends StatelessWidget {
  const _SpeedToggle({required this.slow, required this.onChanged});

  final bool slow;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<bool>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(backgroundColor: AppColors.surface),
      segments: const [
        ButtonSegment(value: true, label: Text('Slow')),
        ButtonSegment(value: false, label: Text('Normal')),
      ],
      selected: {slow},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

SignDemoFrame _lerpFrame(SignDemoFrame a, SignDemoFrame b, double t) {
  List<DemoPoint>? lerp(List<DemoPoint>? p, List<DemoPoint>? q) {
    if (p == null) return q;
    if (q == null) return p;
    return [
      for (var k = 0; k < p.length; k++)
        (
          x: p[k].x + (q[k].x - p[k].x) * t,
          y: p[k].y + (q[k].y - p[k].y) * t,
          z: p[k].z + (q[k].z - p[k].z) * t,
        ),
    ];
  }

  return SignDemoFrame(
    pose: lerp(a.pose, b.pose)!,
    right: lerp(a.right, b.right),
    left: lerp(a.left, b.left),
  );
}
