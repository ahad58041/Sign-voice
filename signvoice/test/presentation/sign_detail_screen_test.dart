import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/theme/app_theme.dart';
import 'package:signvoice/features/library/data/sign_demo_assets.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/sign_detail_screen.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_figure.dart';

import '../helpers/fakes.dart';

/// The sign page of plan 14.14.
void main() {
  Future<void> pumpPage(
    WidgetTester tester,
    SignEntry sign, {
    Size size = const Size(412, 867),
    double textScale = 1,
    ThemeData? theme,
  }) async {
    await tester.runAsync(() => SignDemoAssets.load(rootBundle));
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      AppScope(
        services: await testServices(),
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          home: SignDetailScreen(sign: sign),
        ),
      ),
    );
    // Let the recordings arrive: they load outside the test's clock.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }

  for (final sign in SignCatalogue.all) {
    testWidgets('${sign.id}: all drawn steps fit on the first screen', (
      tester,
    ) async {
      await pumpPage(tester, sign);
      final button = tester.getRect(find.text('Try it'));
      for (final step in sign.steps) {
        final text = find.text(step.text);
        expect(text.hitTestable(), findsOneWidget);
        expect(tester.getRect(text).bottom, lessThan(button.top));
      }
      expect(find.byType(SignFigure), findsNWidgets(sign.steps.length));
    });
  }

  test('every step points at a moment of its recording', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final demos = await SignDemoAssets.load(rootBundle);
    for (final sign in SignCatalogue.all) {
      for (final step in sign.steps) {
        final frames = demos[sign.id]!.frames;
        expect(step.frame, inInclusiveRange(0, frames.length - 1));
        final frame = frames[step.frame];
        expect(frame.right ?? frame.left, isNotNull, reason: step.text);
      }
    }
  });

  testWidgets('a two-handed sign says that the pictures show one hand', (
    tester,
  ) async {
    const note = 'The pictures show one hand. Use both.';
    await pumpPage(tester, SignCatalogue.byId('sick')!);
    expect(find.text(note), findsOneWidget);
    await pumpPage(tester, SignCatalogue.byId('hello')!);
    expect(find.text(note), findsNothing);
  });

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('meets the accessibility guidelines ($name)', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpPage(
        tester,
        SignCatalogue.byId('thank_you')!,
        size: const Size(412, 1500),
        theme: theme,
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      expect(find.bySemanticsLabel('Hear "Thank you"'), findsOneWidget);
      handle.dispose();
    });
  }

  testWidgets('a small phone at twice the text size scrolls, no overflow', (
    tester,
  ) async {
    final sign = SignCatalogue.byId('thank_you')!;
    await pumpPage(tester, sign, size: const Size(360, 640), textScale: 2);
    await tester.scrollUntilVisible(
      find.text('Start and finish'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Try it').hitTestable(), findsOneWidget);
  });
}
