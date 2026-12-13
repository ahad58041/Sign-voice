import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/app.dart';
import 'package:signvoice/core/widgets/folder_card.dart';
import 'package:signvoice/core/widgets/hand_landmarks_illustration.dart';
import 'package:signvoice/features/home/presentation/widgets/sign_of_the_day_folder.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/sign_detail_screen.dart';
import 'package:signvoice/features/settings/presentation/help_screen.dart';

import '../helpers/fakes.dart';

/// The folder Home of plan 14.14.
void main() {
  Future<void> pumpHome(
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
    await tester.pumpWidget(
      SignVoiceApp(services: await testServices(prefs: prefs)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the hand, three folders and the main action', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpHome(tester);

    expect(find.byType(HandLandmarksIllustration), findsOneWidget);
    expect(find.byType(FolderCard), findsNWidgets(3));
    expect(
      find.bySemanticsLabel(
        RegExp(
          '^Sign of the day, ${SignCatalogue.signOfTheDay(DateTime.now()).displayText}, ',
        ),
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Needs and answers'), findsOneWidget);
    expect(find.text('Start signing'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('nothing covers the start button', (tester) async {
    for (final size in const [Size(412, 915), Size(360, 640)]) {
      await pumpHome(tester, size: size);
      final button = tester.getRect(find.byType(FilledButton));
      final bar = tester.getRect(find.byType(NavigationBar));
      expect(button.bottom, lessThanOrEqualTo(bar.top));
      // The folders scroll in the space that ends above the button.
      final scroll = tester.getRect(find.byType(SingleChildScrollView).first);
      expect(scroll.bottom, lessThanOrEqualTo(button.top));
    }
  });

  testWidgets('the front folder opens the sign of the day', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.byType(SignOfTheDayFolder));
    await tester.pumpAndSettle();
    expect(find.byType(SignDetailScreen), findsOneWidget);
  });

  for (final (tab, category) in [
    ('Greetings', SignCategory.greetings),
    ('Needs', SignCategory.needs),
  ]) {
    testWidgets('the $tab tab opens the Library on that category', (
      tester,
    ) async {
      await pumpHome(tester);
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();

      expect(find.text('Sign library'), findsOneWidget);
      expect(
        find.byType(ListTile),
        findsNWidgets(SignCatalogue.inCategory(category).length),
      );
    });
  }

  testWidgets('help opens the signing tips', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.byTooltip('How to sign clearly'));
    await tester.pumpAndSettle();
    expect(find.byType(HelpScreen), findsOneWidget);
  });

  testWidgets('large text turns the folders into full-width buttons', (
    tester,
  ) async {
    await pumpHome(tester, textScale: 2);
    expect(find.byType(FolderCard), findsNothing);
    expect(find.text('Sign of the day'), findsOneWidget);

    await tester.tap(find.text('Greetings'));
    await tester.pumpAndSettle();
    expect(find.text('Sign library'), findsOneWidget);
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
      // Layout errors fail the test; the hand stays, below the buttons.
      await tester.scrollUntilVisible(
        find.byType(HandLandmarksIllustration),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(HandLandmarksIllustration), findsOneWidget);
    });
  }
}
