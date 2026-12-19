import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/services/camera_permissions.dart';
import 'package:signvoice/core/services/tts_service.dart';
import 'package:signvoice/core/theme/app_theme.dart';
import 'package:signvoice/features/translate/presentation/live_translate_screen.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeServiceFactory platform;
  late AppServices services;
  late SilentTtsService tts;

  Future<void> pumpLive(
    WidgetTester tester, {
    FakeServiceFactory? factory,
    Map<String, Object> prefs = const {},
    TtsReadiness readiness = TtsReadiness.ready,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    platform = factory ?? FakeServiceFactory(script: (_) => probs('hello'));
    tts = SilentTtsService(readiness: readiness);
    services = await testServices(platform: platform, prefs: prefs, tts: tts);
    await tester.pumpWidget(
      AppScope(
        services: services,
        child: MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => LiveTranslateScreen.open(context),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  /// Sends [count] frames 100 ms apart and lets the screen react.
  Future<void> feed(WidgetTester tester, int count, {int fromMs = 0}) async {
    for (var i = 0; i < count; i++) {
      platform.source.emit(testFrame(fromMs + i * 100));
    }
    await tester.pump();
    await tester.pump();
  }

  testWidgets('a recognised sign is shown, spoken, felt and saved', (
    tester,
  ) async {
    await pumpLive(tester);
    expect(find.text('Sign to begin'), findsOneWidget);
    expect(find.text('Live'), findsOneWidget);
    expect(platform.device.keepScreenOn, isTrue);

    await feed(tester, 20);

    expect(find.text('Hello'), findsOneWidget);
    expect(find.text('95 percent sure'), findsOneWidget);
    expect(tts.spoken, ['Hello']);
    expect(platform.device.vibrations, 1);
    final saved = await services.history.recent();
    expect(saved.single.signId, 'hello');

    // The highlight ends on its own.
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('"Say it again" repeats the last phrase', (tester) async {
    await pumpLive(tester);
    await feed(tester, 20);
    await tester.tap(find.byTooltip('Say it again'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tts.spoken, ['Hello', 'Hello']);
  });

  testWidgets('mute stops speaking but still shows and saves', (tester) async {
    await pumpLive(tester);
    await tester.tap(find.byTooltip('Mute speech'));
    await tester.pump();
    expect(services.settings.autoSpeak, isFalse);
    expect(find.byTooltip('Speak phrases'), findsOneWidget);

    await feed(tester, 20);
    expect(find.text('Hello'), findsOneWidget);
    expect(tts.spoken, isEmpty);
    expect(await services.history.count(), 1);
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('history off keeps no record', (tester) async {
    await pumpLive(tester, prefs: {'save_history': false});
    await feed(tester, 20);
    expect(find.text('Hello'), findsOneWidget);
    expect(await services.history.count(), 0);
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('a missing voice offers to install one', (tester) async {
    await pumpLive(tester, readiness: TtsReadiness.languageMissing);
    expect(find.text('Install voice'), findsOneWidget);
  });

  testWidgets('volume at zero shows a hint', (tester) async {
    final factory = FakeServiceFactory();
    factory.device.volume = 0;
    await pumpLive(tester, factory: factory);
    expect(find.textContaining('Media volume is off'), findsOneWidget);
  });

  testWidgets('a denied camera explains and asks again', (tester) async {
    await pumpLive(
      tester,
      factory: FakeServiceFactory(permission: CameraPermission.denied),
    );
    expect(find.text('Camera access is needed'), findsOneWidget);
    expect(find.text('Live'), findsNothing);

    platform.cameraPermissions.afterRequest = CameraPermission.granted;
    await tester.tap(find.text('Allow camera'));
    await tester.pumpAndSettle();
    expect(find.text('Camera access is needed'), findsNothing);
    expect(find.text('Live'), findsOneWidget);
  });

  testWidgets('a permanently denied camera opens the settings', (tester) async {
    await pumpLive(
      tester,
      factory: FakeServiceFactory(
        permission: CameraPermission.permanentlyDenied,
      ),
    );
    await tester.tap(find.text('Open settings'));
    await tester.pump();
    expect(platform.cameraPermissions.settingsOpened, 1);
  });

  testWidgets('hints follow the status', (tester) async {
    await pumpLive(tester);
    for (var i = 0; i < 20; i++) {
      platform.source.emit(testFrame(i * 100, pose: false));
    }
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Step back'), findsOneWidget);
  });

  testWidgets('the camera controls sit along the top edge', (tester) async {
    await pumpLive(tester);

    // Phone height is 2400 / 2.625 = 914 dp; the controls were once
    // centred at about 400 dp.
    for (final tooltip in ['Close', 'Use the back camera', 'Options']) {
      expect(
        tester.getCenter(find.byTooltip(tooltip)).dy,
        lessThan(120),
        reason: tooltip,
      );
    }
  });

  testWidgets('switching camera restarts on the back camera', (tester) async {
    await pumpLive(tester);
    await tester.tap(find.byTooltip('Use the back camera'));
    await tester.pumpAndSettle();
    expect(platform.source.starts.length, 2);
    // The button now offers the way back.
    expect(find.byTooltip('Use the front camera'), findsOneWidget);
  });

  testWidgets('options change the saved settings', (tester) async {
    await pumpLive(tester);
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show tracking points'));
    await tester.pumpAndSettle();
    // On by default (user, 13 Dec 2026), so the tap turns it off.
    expect(services.settings.showOverlay, isFalse);
  });

  testWidgets('closing releases the camera and the screen lock', (
    tester,
  ) async {
    await pumpLive(tester);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    // Disposal runs after the route's last frame. Cancelling a stream
    // subscription completes on the real event loop, outside the test's
    // fake clock, so let real time run once.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(find.byType(LiveTranslateScreen), findsNothing);
    expect(platform.source.disposed, isTrue);
    expect(platform.device.keepScreenOn, isFalse);
    expect(platform.classifiers.single, isNotNull);
  });

  testWidgets('the browser preview says it needs the phone', (tester) async {
    await pumpLive(tester, factory: FakeServiceFactory(supportsCamera: false));
    expect(find.text('Live translation needs the phone'), findsOneWidget);
    expect(platform.sources, isEmpty);
  });

  testWidgets('meets the accessibility guidelines', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpLive(tester);
    await feed(tester, 20);
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });
}
