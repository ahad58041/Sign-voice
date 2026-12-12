import 'dart:ui' as ui;

import 'package:flutter/services.dart';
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

  testWidgets('a playing clip moves on every beat, round the loop too', (
    tester,
  ) async {
    // Ten frames a second: a new frame every 100 ms, with no pause at the
    // end or the start of the clip (the clips are closed loops).
    await tester.pumpWidget(
      const SignClipPlayer(asset: 'assets/signs/bye_v00.webp', fps: 10),
    );
    await _decode(tester);
    final data = await tester.runAsync(
      () => rootBundle.load('assets/signs/bye_v00.webp'),
    );
    final codec = await tester.runAsync(
      () => ui.instantiateImageCodec(data!.buffer.asUint8List()),
    );
    final frames = codec!.frameCount;
    codec.dispose();

    var previous = _shown(tester);
    for (var beat = 0; beat < frames + 4; beat++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(_shown(tester), isNot(same(previous)), reason: 'beat $beat');
      previous = _shown(tester);
      // Let the next frame decode before its beat comes.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
    }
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
