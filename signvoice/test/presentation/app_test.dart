import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/app.dart';
import 'package:signvoice/core/services/settings_store.dart';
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

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('home shows the app name and the main action', (tester) async {
    await pumpApp(tester);

    expect(find.text('SignVoice'), findsOneWidget);
    expect(find.text('Start signing'), findsOneWidget);
  });

  testWidgets('no invented numbers or account features remain', (tester) async {
    await pumpApp(tester);

    expect(find.textContaining('50'), findsNothing);
    expect(find.textContaining('Welcome back'), findsNothing);
    expect(find.byIcon(Icons.notifications_none_rounded), findsNothing);
  });

  testWidgets('start signing opens the live screen', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Start signing'));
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
    expect(find.text('Start signing'), findsOneWidget);
  });

  testWidgets('tapping a sign opens its detail page', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Signs');

    await tester.tap(find.text('Thank you').last);
    await tester.pumpAndSettle();

    expect(find.byType(SignDetailScreen), findsOneWidget);
    expect(find.text('Fingertips on your chin'), findsOneWidget);
    expect(find.text('Try it'), findsOneWidget);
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

  testWidgets('the vocabulary row in settings opens the Signs tab', (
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

    await tester.tap(find.text('Hear it'));
    await tester.pump();

    expect((services.tts as SilentTtsService).spoken, [sign.spokenText]);
  });

  testWidgets('the Style setting switches to the classic design and back', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final services = await testServices();
    await tester.pumpWidget(SignVoiceApp(services: services));
    await tester.pumpAndSettle();
    expect(find.text('Start signing'), findsOneWidget);

    await openTab(tester, 'Settings');
    await tester.tap(find.text('Classic'));
    await tester.pumpAndSettle();
    expect(services.settings.uiStyle, UiStyle.classic);
    // Still on Settings after the switch.
    expect(find.text('Style'), findsOneWidget);

    await openTab(tester, 'Home');
    expect(find.text('Start translating'), findsOneWidget);
    await openTab(tester, 'Signs');
    expect(find.text('Sign library'), findsOneWidget);

    await openTab(tester, 'Settings');
    await tester.tap(find.text('Folders'));
    await tester.pumpAndSettle();
    await openTab(tester, 'Home');
    expect(find.text('Start signing'), findsOneWidget);
  });
}
