import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/features/recognition/domain/landmark_contract.dart';
import 'package:signvoice/features/recognition/domain/landmark_frame.dart';

/// Plan 13.6: the Dart contract code must give the same grid features as
/// `ml/src/contract.py` on the fixture written by
/// `ml/tools/make_contract_fixtures.py`.
void main() {
  final fixture = jsonDecode(
    File('test/fixtures/contract_parity.json').readAsStringSync(),
  ) as Map<String, Object?>;
  final fps = (fixture['fps']! as num).toDouble();
  final tolerance = (fixture['tolerance']! as num).toDouble();

  for (final c in (fixture['cases']! as List).cast<Map<String, Object?>>()) {
    test('parity: ${c['name']}', () {
      final width = c['image_w']! as int;
      final height = c['image_h']! as int;
      final frames = [
        for (final f in c['frames']! as List)
          LandmarkFrame.fromClipJson(f, imageWidth: width, imageHeight: height),
      ];
      final sampler = GridSampler(fps);
      final extractor = FeatureExtractor(leftHanded: c['left_handed']! as bool);
      final grid = [for (final f in frames) ...sampler.add(f)];
      final expected = c['grid_features']! as List;
      expect(grid.length, expected.length, reason: 'grid frame count');
      for (var i = 0; i < grid.length; i++) {
        final got = extractor.features(grid[i]);
        final want = expected[i] as List?;
        if (want == null) {
          expect(got, isNull, reason: 'grid frame $i should have no pose');
          continue;
        }
        expect(got, isNotNull, reason: 'grid frame $i should have features');
        for (var k = 0; k < want.length; k++) {
          expect(
            got![k],
            closeTo((want[k] as num).toDouble(), tolerance),
            reason: 'grid frame $i, feature $k',
          );
        }
      }
    });
  }
}
