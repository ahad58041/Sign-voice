import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/features/library/data/sign_demo_assets.dart';
import 'package:signvoice/features/library/domain/sign_demo.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_clip_player.dart';

/// The 3D signer performing a sign, looped with a short pause at each end.
///
/// The clip is pre-rendered from a real signer's recording (see
/// `tools/avatar/`). The controls under the picture play or pause and
/// switch between slow and normal speed. Starts paused on the clearest
/// frame when the system asks for reduced motion.
class SignDemoView extends StatefulWidget {
  const SignDemoView({
    super.key,
    required this.signId,
    required this.demo,
    required this.signName,
    this.compact = false,
  });

  /// Catalogue id, which names the clip asset.
  final String signId;

  /// The recording the clip was rendered from: frame rate and key frame.
  final SignDemo demo;

  /// Used in the screen reader description, for example "Hello".
  final String signName;

  /// Small looping version without controls, for the practice screen.
  final bool compact;

  /// Slow is the default: the recorded signs last under a second.
  static const double slowSpeed = 0.5;
  static const double normalSpeed = 1;

  @override
  State<SignDemoView> createState() => _SignDemoViewState();
}

class _SignDemoViewState extends State<SignDemoView> {
  bool? _playing;
  double _speed = SignDemoView.slowSpeed;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _playing ??= !MediaQuery.disableAnimationsOf(context);
  }

  @override
  Widget build(BuildContext context) {
    final playing = _playing ?? true;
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
            // The small version zooms in on the head and hands.
            child: Transform.scale(
              scale: widget.compact ? 1.4 : 1,
              alignment: const Alignment(0, -0.7),
              child: SignClipPlayer(
                asset: SignDemoAssets.clip(widget.signId),
                fps: widget.demo.fps * SignDemoAssets.clipFramesPerRecorded,
                speed: _speed,
                playing: playing,
                stillFrame:
                    widget.demo.keyFrameIndex *
                    SignDemoAssets.clipFramesPerRecorded,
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
              onChanged: (slow) => setState(
                () => _speed = slow
                    ? SignDemoView.slowSpeed
                    : SignDemoView.normalSpeed,
              ),
            ),
            const Spacer(),
            IconButton.filled(
              // The theme's grey icon colour would otherwise win over the
              // filled button's white (Flutter applies ThemeData.iconTheme
              // to every IconButton).
              style: IconButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
              ),
              tooltip: playing ? 'Pause the signer' : 'Play the signer',
              icon: Icon(
                playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
              onPressed: () => setState(() => _playing = !playing),
            ),
          ],
        ),
      ],
    );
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
