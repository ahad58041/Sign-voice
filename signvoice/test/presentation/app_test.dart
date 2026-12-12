import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/app.dart';
import 'package:signvoice/core/services/tts_service.dart';
import 'package:signvoice/core/widgets/camera_scaffold.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/sign_detail_screen.dart';
import 'package:signvoice/features/translate/presentation/live_translate_screen.dart';

import '../helpers/fakes.dart';

void main() {
  // A tall phone-sized surface so whole screens build without scrolling.
  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(SignVoiceApp(services: await testServices()));
    await tester.pumpAndSettle();
  }

  // The lower part of Home (recent translations) is below the first screen.
  Future<void> scrollHomeTo(WidgetTester tester, Finder finder) async {
    await tester.dragUntilVisible(
      finder,
      find.byType(ListView).first,
      const Offset(0, -300),
    );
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
    await scrollHomeTo(tester, find.text('No translations yet'));
    expect(find.text('No translations yet'), findsOneWidget);
  });

  testWidgets('no invented numbers or account features remain', (tester) async {
    await pumpApp(tester);

    expect(find.textContaining('50'), findsNothing);
    expect(find.textContaining('Welcome back'), findsNothing);
    expect(find.byIcon(Icons.notifications_none_rounded), findsNothing);
  });

  testWidgets('the sample phrase on the header speaks Hello', (tester) async {
    final services = await testServices();
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(SignVoiceApp(services: services));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Hear a sample: Hello'));
    await tester.pump();
    expect((services.tts as SilentTtsService).spoken, ['Hello']);
  });

  testWidgets('start translating opens the live screen', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Start translating'));
    await tester.pumpAndSettle();

    expect(find.byType(LiveTranslateScreen), findsOneWidget);
    expect(find.text('Sign to begin'), findsOneWidget);
    // Dark camera view: light status bar icons even in the light theme.
    final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find
          .descendant(
            of: find.byType(CameraScaffold),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .first,
    );
    expect(region.value.statusBarIconBrightness, Brightness.light);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(LiveTranslateScreen), findsNothing);
  });

  testWidgets('first launch shows onboarding, which ends on the dashboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final services = await testServices(onboarded: false);
    await tester.pumpWidget(SignVoiceApp(services: services));
    await tester.pumpAndSettle();

    expect(find.text('Signs become speech'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Camera access'), findsOneWidget);
    await tester.tap(find.text('Allow camera'));
    await tester.pumpAndSettle();

    expect(services.settings.onboardingDone, isTrue);
    expect(find.text('Start translating'), findsOneWidget);
  });

  testWidgets('a saved phrase shows under recent translations', (tester) async {
    final services = await testServices();
    await services.history.add(
      signId: 'water',
      phrase: 'Water',
      confidence: 0.9,
    );
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(SignVoiceApp(services: services));
    await tester.pumpAndSettle();

    final saved = find.descendant(
      of: find.byType(ListTile),
      matching: find.text('Water'),
    );
    await scrollHomeTo(tester, saved);
    expect(find.text('No translations yet'), findsNothing);
    expect(saved, findsOneWidget);
  });

  testWidgets('"See all" switches to the Library tab with every sign', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('See all').first);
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

    await tester.scrollUntilVisible(
      find.text('How to sign clearly'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('How to sign clearly'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('How to sign clearly'));
    await tester.pumpAndSettle();

    expect(find.text('Face the light'), findsOneWidget);
  });

  testWidgets('the vocabulary row in settings opens the Library tab', (
    tester,
  ) async {
    await pumpApp(tester);
    await openTab(tester, 'Settings');

    await tester.scrollUntilVisible(
      find.text('Vocabulary'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    // The row sits just above the navigation bar at this size, so call
    // its tap handler instead of hit-testing near the bar's edge.
    final row = tester.widget<ListTile>(
      find.ancestor(
        of: find.text('Vocabulary'),
        matching: find.byType(ListTile),
      ),
    );
    row.onTap!();
    await tester.pumpAndSettle();

    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 1);
  });

  testWidgets('the sign detail page speaks the sign', (tester) async {
    final services = await testServices();
    await tester.pumpWidget(SignVoiceApp(services: services));
    await tester.pumpAndSettle();
    final sign = SignCatalogue.byId('thank_you')!;
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    unawaited(SignDetailScreen.open(navigator.context, sign));
    await tester.pumpAndSettle();

    // The button sits under the 3D signer.
    final hear = find.byTooltip('Hear "${sign.spokenText}"');
    await tester.scrollUntilVisible(hear, 200);
    await tester.tap(hear);
    await tester.pump();

    expect((services.tts as SilentTtsService).spoken, [sign.spokenText]);
  });
}
