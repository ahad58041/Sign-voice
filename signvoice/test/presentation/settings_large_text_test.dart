import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/app.dart';

import '../helpers/fakes.dart';

/// Found on the phone at font scale 2.0 (12 Dec 2026): the Theme control
/// broke "System" in the middle of the word. Segment labels stay on one
/// line and shrink to fit instead.
void main() {
  testWidgets('segment labels stay on one line at 2.0 on a 360 dp phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640) * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(SignVoiceApp(services: await testServices()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();

    final oneLine = tester.getSize(find.text('Dark')).height;
    for (final label in ['System', 'Light', 'Dark']) {
      expect(
        tester.getSize(find.text(label)).height,
        closeTo(oneLine, 0.5),
        reason: '"$label" wraps onto a second line',
      );
    }
    expect(tester.takeException(), isNull);
  });
}
