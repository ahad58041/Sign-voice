import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/core/theme/hand_colors.dart';
import 'package:signvoice/core/widgets/hand_landmarks_illustration.dart';
import 'package:signvoice/core/widgets/printed_hand.dart';

double _tipToWrist(List<HandPoint> hand, int tip) =>
    math.sqrt(hand[tip].x * hand[tip].x + hand[tip].y * hand[tip].y);

void main() {
  test('every moment of the cycle has the 21 MediaPipe landmarks', () {
    for (var t = 0.0; t < 1; t += 0.01) {
      final hand = HandLandmarksIllustration.landmarksAt(t);
      expect(hand, hasLength(21));
      expect(hand.every((p) => p.x.isFinite && p.y.isFinite), isTrue);
    }
  });

  test('the hand opens and closes into a fist', () {
    // Shape 0 is the open hand, shape 1 the fist (eight shapes per cycle).
    final open = HandLandmarksIllustration.landmarksAt(0.1 / 8);
    final fist = HandLandmarksIllustration.landmarksAt(1.1 / 8);
    expect(_tipToWrist(fist, 12), lessThan(_tipToWrist(open, 12) * 0.7));
  });

  test('the thumbs up raises the thumb above the curled fingers', () {
    final up = HandLandmarksIllustration.landmarksAt(2.2 / 8);
    expect(up[4].y, greaterThan(up[8].y + 0.1));
  });

  testWidgets('keeps moving, and stands still with reduced motion', (
    tester,
  ) async {
    Widget host({required bool still}) => MediaQuery(
      data: MediaQueryData(disableAnimations: still),
      child: const SizedBox(
        width: 300,
        height: 200,
        child: HandLandmarksIllustration(),
      ),
    );

    await tester.pumpWidget(host(still: false));
    expect(tester.hasRunningAnimations, isTrue);

    await tester.pumpWidget(host(still: true));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('repaints when it is given new colours', (tester) async {
    Widget host(HandIllustrationColors colors) => MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: SizedBox(
        width: 300,
        height: 200,
        child: HandLandmarksIllustration(colors: colors),
      ),
    );
    CustomPainter painter() => tester
        .widget<CustomPaint>(
          find.descendant(
            of: find.byType(HandLandmarksIllustration),
            matching: find.byType(CustomPaint),
          ),
        )
        .painter!;

    await tester.pumpWidget(host(HandIllustrationColors.mid));
    final light = painter();
    await tester.pumpWidget(host(HandIllustrationColors.mid));
    expect(painter().shouldRepaint(light), isFalse);
    await tester.pumpWidget(host(HandIllustrationColors.deep));
    expect(painter().shouldRepaint(light), isTrue);
  });
}
