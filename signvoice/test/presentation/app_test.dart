import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/app.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/sign_detail_screen.dart';

void main() {
  // A tall phone-sized surface so whole screens build without scrolling.
  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SignVoiceApp());
    await tester.pumpAndSettle();
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('home shows the app name, main action and real sign count', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('SignVoice'), findsOneWidget);
    expect(find.text('Start translating'), findsOneWidget);
    expect(find.text('${SignCatalogue.length} ASL signs'), findsOneWidget);
    expect(find.text('No translations yet'), findsOneWidget);
  });

  testWidgets('no invented numbers or account features remain', (tester) async {
    await pumpApp(tester);

    expect(find.textContaining('50'), findsNothing);
    expect(find.textContaining('Welcome back'), findsNothing);
    expect(find.byIcon(Icons.notifications_none_rounded), findsNothing);
  });

  testWidgets('start translating explains that it is not built yet', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Start translating'));
    await tester.pump();

    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('"See all" switches to the Library tab with every sign', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();

    expect(find.text('Sign library'), findsOneWidget);
    for (final sign in SignCatalogue.all) {
      expect(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.text(sign.displayText),
        ),
        findsOneWidget,
        reason: sign.id,
      );
    }
  });

  testWidgets('category chip filters the library', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Library');

    await tester.tap(
      find.descendant(
        of: find.byType(ChoiceChip),
        matching: find.textContaining(SignCategory.greetings.label),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ListTile), findsNWidgets(4));
    expect(
      find.descendant(of: find.byType(ListTile), matching: find.text('Water')),
      findsNothing,
    );
  });

  testWidgets('tapping a sign opens its detail page', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Library');

    await tester.tap(find.text('Thank you'));
    await tester.pumpAndSettle();

    expect(find.byType(SignDetailScreen), findsOneWidget);
    expect(find.text('How to sign'), findsOneWidget);
    expect(find.text('What the camera looks for'), findsOneWidget);
  });

  testWidgets('back on another tab returns to Home', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Settings');

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    await navigator.maybePop();
    await tester.pumpAndSettle();

    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 0);
  });

  testWidgets('settings opens the help page', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Settings');

    await tester.tap(find.text('How to sign clearly'));
    await tester.pumpAndSettle();

    expect(find.text('Face the light'), findsOneWidget);
  });
}
