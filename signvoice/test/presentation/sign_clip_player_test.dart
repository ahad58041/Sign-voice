import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/features/library/presentation/widgets/sign_clip_player.dart';

/// Lets the real asset load and image decoding finish.
Future<void> _decode(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
}

ui.Image? _shown(WidgetTester tester) =>
    tester.widget<RawImage>(find.byType(RawImage)).image;

void main() {
  testWidgets('a paused clip shows its still frame', (tester) async {
    await tester.pumpWidget(
      const SignClipPlayer(
        asset: 'assets/signs/bye_v00.webp',
        fps: 60,
        playing: false,
        stillFrame: 4,
      ),
    );
    expect(_shown(tester), isNull);
    await _decode(tester);
    expect(_shown(tester), isNotNull);
  });

  testWidgets('a missing clip leaves the stage empty', (tester) async {
    await tester.pumpWidget(
      const SignClipPlayer(asset: 'assets/signs/none.webp', fps: 60),
    );
    await _decode(tester);
    expect(_shown(tester), isNull);
    expect(tester.takeException(), isNull);
  });
}
