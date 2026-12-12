import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/features/library/data/sign_demo_assets.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';

void main() {
  test('every sign has its still, turn pictures and a clip per view', () {
    final missing = [
      for (final sign in SignCatalogue.all)
        for (final asset in [
          SignDemoAssets.still(sign.id),
          SignDemoAssets.turn(sign.id),
          for (var v = 0; v < SignDemoAssets.views; v++)
            SignDemoAssets.clip(sign.id, view: v),
        ])
          if (!File(asset).existsSync()) asset,
    ];
    expect(missing, isEmpty, reason: 'Run tools/avatar/pack.py');
  });
}
