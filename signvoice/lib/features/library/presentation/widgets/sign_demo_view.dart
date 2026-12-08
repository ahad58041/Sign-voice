import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/features/library/domain/sign_demo.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_demo_painter.dart';

/// The moving drawing of a sign, looped at half speed with a short pause at
/// each end, and a play/pause button. Starts paused on the clearest frame
/// when the system asks for reduced motion.
class SignDemoView extends StatefulWidget {
  const SignDemoView({super.key, required this.demo, required this.signName});

  final SignDemo demo;

  /// Used in the screen reader description, for example "Hello".
  final String signName;

  /// Half speed: the recorded signs last under a second, too quick to follow.
  static const double playbackSpeed = 0.5;
  static const Duration holdStart = Duration(milliseconds: 400);
  static const Duration holdEnd = Duration(milliseconds: 900);

  /// Number of earlier fingertip positions drawn as a trail.
  static const int trailLength = 8;

  @override
  State<SignDemoView> createState() => _SignDemoViewState();
}

class _SignDemoViewState extends State<SignDemoView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  Duration get _movement =>
      widget.demo.duration * (1 / SignDemoView.playbackSpeed);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: SignDemoView.holdStart + _movement + SignDemoView.holdEnd,
    );
  }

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

    return Semantics(
      label:
          'Drawing of a signer making the sign ${widget.signName}, traced '
          "from a real signer's movement.",
      image: true,
      child: AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.ink,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final position = _framePosition();
                      return CustomPaint(
                        painter: SignDemoPainter(
                          frame: _frameAt(position),
                          trail: _trail(position),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Positioned(
                right: AppSpacing.sm,
                bottom: AppSpacing.sm,
                child: IconButton.filledTonal(
                  tooltip: playing ? 'Pause the drawing' : 'Play the drawing',
                  icon: Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                  onPressed: _toggle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  SignDemoFrame _frameAt(double position) {
    final frames = widget.demo.frames;
    final i = position.floor().clamp(0, frames.length - 1);
    final j = (i + 1).clamp(0, frames.length - 1);
    return _lerpFrame(frames[i], frames[j], position - i);
  }

  List<DemoPoint> _trail(double position) {
    final frames = widget.demo.frames;
    final now = position.floor();
    final trail = <DemoPoint>[];
    for (var i = now - SignDemoView.trailLength; i < now; i++) {
      if (i < 0) continue;
      final hand = frames[i].right ?? frames[i].left;
      if (hand != null) trail.add(hand[8]);
    }
    return trail;
  }
}

SignDemoFrame _lerpFrame(SignDemoFrame a, SignDemoFrame b, double t) {
  List<DemoPoint>? lerp(List<DemoPoint>? p, List<DemoPoint>? q) {
    if (p == null) return q;
    if (q == null) return p;
    return [
      for (var k = 0; k < p.length; k++)
        (x: p[k].x + (q[k].x - p[k].x) * t, y: p[k].y + (q[k].y - p[k].y) * t),
    ];
  }

  return SignDemoFrame(
    pose: lerp(a.pose, b.pose)!,
    right: lerp(a.right, b.right),
    left: lerp(a.left, b.left),
  );
}
