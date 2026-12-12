import 'dart:ui' show SemanticsAction;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/app.dart';

import '../helpers/fakes.dart';

/// Checks every tab against Flutter's accessibility guidelines: 48 dp tap
/// targets, labelled tap targets and text contrast (CLAUDE.md section 5).
void main() {
  for (final mode in ['light', 'dark']) {
    for (final tab in ['Home', 'Library', 'History', 'Settings']) {
      testWidgets('$tab tab meets the accessibility guidelines ($mode)', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        tester.view.physicalSize = const Size(1080, 3200);
        tester.view.devicePixelRatio = 2.625;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          SignVoiceApp(
            services: await testServices(prefs: {'theme_mode': mode}),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(tab),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  }

  testWidgets('the speech sliders say their setting and value once', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(SignVoiceApp(services: await testServices()));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Settings'),
      ),
    );
    await tester.pumpAndSettle();

    // The slider is its own node (TalkBack reads it alone): the one that
    // can be turned up.
    final rate = find.semantics
        .byAction(SemanticsAction.increase)
        .evaluate()
        .first;
    expect(rate.label, isEmpty);
    expect(rate.value, 'Speaking rate, Normal');
    handle.dispose();
  });
}
