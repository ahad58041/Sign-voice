import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:signvoice/core/constants/app_info.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/core/widgets/brand_mark.dart';

/// Shows the moving splash once, then [child] (plan 14.14): the hand rises,
/// the voice marks pop out, the name fades in. It continues Android's own
/// splash, which has the same colour and logo.
///
/// With reduced motion there is no moving splash: the app opens directly.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.child});

  /// Length of the animation, kept under a second: it delays every start.
  static const Duration length = Duration(milliseconds: 850);

  final Widget child;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: SplashGate.length,
  )..addStatusListener(_onStatus);
  bool _done = false;

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) setState(() => _done = true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_done) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _done = true;
    } else if (!_clock.isAnimating) {
      _clock.forward().ignore();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _done ? widget.child : _Splash(clock: _clock);
}

class _Splash extends StatelessWidget {
  const _Splash({required this.clock});

  final Animation<double> clock;

  static double _part(double t, double from, double to, Curve curve) =>
      curve.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.ink,
        body: Center(
          child: AnimatedBuilder(
            animation: clock,
            builder: (context, _) {
              final t = clock.value;
              final rise = _part(t, 0, 0.5, Curves.easeOutBack);
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Transform.translate(
                    offset: Offset(0, 90 * (1 - rise)),
                    child: Transform.rotate(
                      angle: -0.3 * (1 - rise),
                      child: Opacity(
                        opacity: _part(t, 0, 0.25, Curves.easeOut),
                        child: BrandMark(
                          size: 210,
                          color: AppColors.yellow,
                          voice: _part(t, 0.45, 0.7, Curves.easeOut),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Opacity(
                    opacity: _part(t, 0.6, 0.85, Curves.easeOut),
                    child: Text(
                      AppInfo.name,
                      textScaler: TextScaler.noScaling,
                      style: Theme.of(context).textTheme.displaySmall
                          ?.copyWith(color: AppColors.yellow),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
