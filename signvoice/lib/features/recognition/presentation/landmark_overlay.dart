import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/features/recognition/domain/hand_topology.dart';
import 'package:signvoice/features/recognition/domain/landmark_frame.dart';

/// Draws the hands and pose anchors of one [LandmarkFrame] over a camera
/// preview of the same size.
///
/// Landmarks are in the canonical, unmirrored frame (plan 4.1); they are
/// mirrored here only when [mirrored] is true because the preview under
/// them is mirrored. The signer's right hand is drawn in mint, the left in
/// cream, so the handedness check of the spike (plan 10.3) can be read off
/// the screen. Decorative for screen readers; the status text says the same.
class LandmarkOverlay extends StatelessWidget {
  const LandmarkOverlay({
    super.key,
    required this.frame,
    required this.mirrored,
  });

  final LandmarkFrame? frame;
  final bool mirrored;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        painter: _OverlayPainter(frame, mirrored),
        size: Size.infinite,
      ),
    );
  }
}

class _OverlayPainter extends CustomPainter {
  _OverlayPainter(this.frame, this.mirrored);

  final LandmarkFrame? frame;
  final bool mirrored;

  @override
  void paint(Canvas canvas, Size size) {
    final current = frame;
    if (current == null) return;

    Offset toScreen(double x, double y) =>
        Offset((mirrored ? 1 - x : x) * size.width, y * size.height);

    for (final hand in current.hands) {
      final color = hand.side == HandSide.personRight
          ? AppColors.accentOnDark
          : AppColors.onDark;
      final bone = Paint()
        ..color = color
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      final joint = Paint()..color = color;
      final points = [for (final p in hand.points) toScreen(p.x, p.y)];
      for (final (from, to) in HandTopology.connections) {
        canvas.drawLine(points[from], points[to], bone);
      }
      for (final p in points) {
        canvas.drawCircle(p, 4, joint);
      }
    }

    final pose = current.pose;
    if (pose != null) {
      final anchor = Paint()..color = AppColors.live;
      final line = Paint()
        ..color = AppColors.live
        ..strokeWidth = 2;
      final left = toScreen(pose.leftShoulder.x, pose.leftShoulder.y);
      final right = toScreen(pose.rightShoulder.x, pose.rightShoulder.y);
      canvas.drawLine(left, right, line);
      for (final p in [pose.nose, pose.leftShoulder, pose.rightShoulder]) {
        canvas.drawCircle(toScreen(p.x, p.y), 6, anchor);
      }
    }
  }

  @override
  bool shouldRepaint(_OverlayPainter old) =>
      old.frame != frame || old.mirrored != mirrored;
}
