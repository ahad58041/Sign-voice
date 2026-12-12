import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/app.dart';
import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/services/settings_store.dart';
import 'package:signvoice/core/widgets/hand_landmarks_illustration.dart';
import 'package:signvoice/features/home/presentation/widgets/sign_of_the_day_card.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/sign_detail_screen.dart';

import '../helpers/fakes.dart';

/// The pastel bento Home of plan 14.13.
void main() {
  Future<AppServices> pumpHome(
    WidgetTester tester, {
    Size size = const Size(412, 915),
    double textScale = 1,
    Map<String, Object> prefs = const {},
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final services = await testServices(prefs: prefs);
    await tester.pumpWidget(SignVoiceApp(services: services));
    await tester.pumpAndSettle();
    return services;
  }

  final homeList = find.byType(ListView).first;

  testWidgets('keeps the hand, the sample, the main action and the tiles', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpHome(tester);

    expect(find.byType(HandLandmarksIllustration), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Illustration: the camera tracks 21 points on the hand.',
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Hear a sample: Hello'), findsOneWidget);
    expect(find.text('Start translating'), findsOneWidget);
    expect(find.text('Sign of the day'), findsOneWidget);
    expect(find.text('${SignCatalogue.length} ASL signs'), findsOneWidget);
    expect(find.text('Works offline'), findsOneWidget);
    expect(find.byTooltip('How to sign clearly'), findsOneWidget);
    expect(find.byTooltip('Switch to dark mode'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('every sign has a tile in the sign row', (tester) async {
    await pumpHome(tester, size: const Size(412, 2400));
    final row = find.byType(SingleChildScrollView).first;
    for (final sign in SignCatalogue.all) {
      await tester.dragUntilVisible(
        find.descendant(of: row, matching: find.text(sign.displayText)),
        row,
        const Offset(-120, 0),
      );
      expect(
        find.descendant(of: row, matching: find.text(sign.displayText)),
        findsOneWidget,
        reason: sign.id,
      );
    }
  });

  testWidgets('a sign tile and the sign of the day open the sign page', (
    tester,
  ) async {
    await pumpHome(tester, size: const Size(412, 2400));

    await tester.tap(
      find.descendant(
        of: find.byType(SingleChildScrollView).first,
        matching: find.text('Hello'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SignDetailScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SignOfTheDayCard));
    await tester.pumpAndSettle();
    expect(find.byType(SignDetailScreen), findsOneWidget);
  });

  testWidgets('the status tile opens the Library', (tester) async {
    await pumpHome(tester);

    await tester.tap(find.text('${SignCatalogue.length} ASL signs'));
    await tester.pumpAndSettle();
    expect(find.text('Sign library'), findsOneWidget);
  });

  testWidgets('the theme button switches theme and remembers it', (
    tester,
  ) async {
    final services = await pumpHome(tester);
    BuildContext home() => tester.element(find.text('Start translating'));
    expect(Theme.of(home()).brightness, Brightness.light);

    await tester.tap(find.byTooltip('Switch to dark mode'));
    await tester.pumpAndSettle();
    expect(services.settings.appearance, Appearance.dark);
    expect(Theme.of(home()).brightness, Brightness.dark);

    await tester.tap(find.byTooltip('Switch to light mode'));
    await tester.pumpAndSettle();
    expect(services.settings.appearance, Appearance.light);
  });

  testWidgets('the greeting adds a stored name', (tester) async {
    await pumpHome(tester, prefs: {'display_name': 'Ahad'});
    expect(find.textContaining(RegExp(r'^Good \w+, Ahad$')), findsOneWidget);
  });

  for (final mode in ['light', 'dark']) {
    testWidgets('no overflow at 2x text on a 360 dp phone ($mode)', (
      tester,
    ) async {
      await pumpHome(
        tester,
        size: const Size(360, 640),
        textScale: 2,
        prefs: {'theme_mode': mode},
      );
      // Layout errors fail the test; scroll to the end to lay out all of it.
      for (var i = 0; i < 12; i++) {
        await tester.drag(homeList, const Offset(0, -400));
        await tester.pumpAndSettle();
      }
      expect(
        find.text('Runs on this phone. No account, nothing uploaded.'),
        findsOneWidget,
      );
    });
  }

  testWidgets('the two tiles sit side by side, and stack at large text', (
    tester,
  ) async {
    await pumpHome(tester, size: const Size(412, 2400));
    var day = tester.getRect(find.byType(SignOfTheDayCard));
    var status = tester.getRect(
      find
          .ancestor(
            of: find.text('${SignCatalogue.length} ASL signs'),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(day.top, status.top);
    expect(day.height, status.height);

    await pumpHome(tester, size: const Size(412, 2400), textScale: 1.5);
    day = tester.getRect(find.byType(SignOfTheDayCard));
    status = tester.getRect(
      find
          .ancestor(
            of: find.text('${SignCatalogue.length} ASL signs'),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(day.left, status.left);
    expect(status.top, greaterThan(day.bottom));
  });
}
