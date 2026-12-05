import 'package:flutter/material.dart';

import 'package:signvoice/core/theme/app_colors.dart';

/// Drawing of an open hand as MediaPipe sees it: 21 landmarks joined by the
/// hand connections, inside camera viewfinder corners.
///
/// It explains the idea of the app (the camera tracks points on the hand)
/// without stock photos. Purely decorative, so it is hidden from screen
/// readers; the surrounding text carries the meaning.
class HandLandmarksIllustration extends StatelessWidget {
  const HandLandmarksIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: CustomPaint(painter: _HandPainter(), size: Size.infinite),
    );
  }
}

class _HandPainter extends CustomPainter {
  const _HandPainter();

  // An open right hand, palm to the camera, in a unit square (y grows down).
  // Index order follows MediaPipe: 0 wrist, 1-4 thumb, 5-8 index,
  // 9-12 middle, 13-16 ring, 17-20 little finger.
  static const List<Offset> _points = [
    Offset(0.52, 0.92),
    Offset(0.37, 0.82),
    Offset(0.28, 0.71),
    Offset(0.22, 0.61),
    Offset(0.16, 0.52),
    Offset(0.41, 0.56),
    Offset(0.39, 0.41),
    Offset(0.38, 0.31),
    Offset(0.37, 0.21),
    Offset(0.51, 0.54),
    Offset(0.51, 0.37),
    Offset(0.51, 0.25),
    Offset(0.51, 0.14),
    Offset(0.61, 0.56),
    Offset(0.63, 0.41),
    Offset(0.64, 0.31),
    Offset(0.65, 0.22),
    Offset(0.70, 0.61),
    Offset(0.74, 0.50),
    Offset(0.77, 0.42),
    Offset(0.79, 0.34),
  ];

  // MediaPipe HAND_CONNECTIONS.
  static const List<(int, int)> _connections = [
    (0, 1),
    (1, 2),
    (2, 3),
    (3, 4),
    (0, 5),
    (5, 6),
    (6, 7),
    (7, 8),
    (5, 9),
    (9, 10),
    (10, 11),
    (11, 12),
    (9, 13),
    (13, 14),
    (14, 15),
    (15, 16),
    (13, 17),
    (0, 17),
    (17, 18),
    (18, 19),
    (19, 20),
  ];

  static const List<int> _fingertips = [4, 8, 12, 16, 20];

  @override
  void paint(Canvas canvas, Size size) {
    _paintCorners(canvas, size);

    // Fit the unit square into the middle of the panel.
    final side = size.shortestSide * 0.82;
    final origin = Offset((size.width - side) / 2, (size.height - side) / 2);
    Offset place(int index) => origin + _points[index] * side;

    final bonePaint = Paint()
      ..color = AppColors.mint.withValues(alpha: 0.85)
      ..strokeWidth = side * 0.014
      ..strokeCap = StrokeCap.round;
    for (final (from, to) in _connections) {
      canvas.drawLine(place(from), place(to), bonePaint);
    }

    final jointRadius = side * 0.018;
    final jointPaint = Paint()..color = AppColors.cream;
    final tipPaint = Paint()..color = AppColors.mint;
    final haloPaint = Paint()..color = AppColors.mint.withValues(alpha: 0.22);

    for (var i = 0; i < _points.length; i++) {
      final centre = place(i);
      if (_fingertips.contains(i)) {
        canvas.drawCircle(centre, jointRadius * 2.4, haloPaint);
        canvas.drawCircle(centre, jointRadius * 1.25, tipPaint);
      } else {
        canvas.drawCircle(centre, jointRadius, jointPaint);
      }
    }
  }

  void _paintCorners(Canvas canvas, Size size) {
    final inset = size.shortestSide * 0.08;
    final arm = size.shortestSide * 0.12;
    final paint = Paint()
      ..color = AppColors.mintSoft.withValues(alpha: 0.55)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final left = inset;
    final top = inset;
    final right = size.width - inset;
    final bottom = size.height - inset;

    final path = Path()
      ..moveTo(left, top + arm)
      ..lineTo(left, top)
      ..lineTo(left + arm, top)
      ..moveTo(right - arm, top)
      ..lineTo(right, top)
      ..lineTo(right, top + arm)
      ..moveTo(right, bottom - arm)
      ..lineTo(right, bottom)
      ..lineTo(right - arm, bottom)
      ..moveTo(left + arm, bottom)
      ..lineTo(left, bottom)
      ..lineTo(left, bottom - arm);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_HandPainter oldDelegate) => false;
}
