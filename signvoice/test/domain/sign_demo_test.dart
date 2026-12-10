import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/features/library/data/sign_demo_assets.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/domain/sign_demo.dart';

Map<String, Object?> _bundled() =>
    jsonDecode(File(SignDemoAssets.path).readAsStringSync())
        as Map<String, Object?>;

void main() {
  test('the bundled file has a drawing for every catalogue sign', () {
    final set = SignDemoSet.fromJson(_bundled());

    for (final sign in SignCatalogue.all) {
      final demo = set[sign.id];
      expect(demo, isNotNull, reason: sign.id);
      expect(demo!.frames.length, greaterThanOrEqualTo(10), reason: sign.id);
      expect(demo.frames.every((f) => f.pose.length == 11), isTrue);
      // The moving hand is in view for most of the clip.
      final withHand = demo.frames.where((f) => f.right != null).length;
      expect(withHand / demo.frames.length, greaterThan(0.8), reason: sign.id);
    }
    expect(set.source, contains('CC BY 4.0'));
    // Version 2 has depth: hands are somewhere in front of the shoulders.
    final hello = set['hello']!;
    final z = [for (final f in hello.frames) f.right?[0].z ?? 0];
    expect(z.reduce((a, b) => a > b ? a : b), greaterThan(0.1));
  });

  test('key frame is where the index fingertip moved furthest', () {
    List<DemoPoint> hand(double x) => [
      for (var i = 0; i < 21; i++) (x: x, y: 0.0, z: 0.0),
    ];
    final pose = [for (var i = 0; i < 11; i++) (x: 0.0, y: 0.0, z: 0.0)];
    final far = SignDemoFrame(pose: pose, right: hand(0.9));
    final demo = SignDemo(
      fps: 30,
      frames: [
        SignDemoFrame(pose: pose, right: hand(0)),
        SignDemoFrame(pose: pose, right: hand(0.3)),
        far,
        SignDemoFrame(pose: pose, right: hand(0.5)),
      ],
    );

    expect(demo.keyFrame, same(far));
    expect(demo.duration, const Duration(microseconds: 133333));
  });

  test('a file of another version or point order is refused', () {
    final json = _bundled();

    expect(
      () => SignDemoSet.fromJson({...json, 'version': 1}),
      throwsFormatException,
    );
    expect(
      () => SignDemoSet.fromJson({
        ...json,
        'pose_points': [0, 1, 2],
      }),
      throwsFormatException,
    );
  });
}
