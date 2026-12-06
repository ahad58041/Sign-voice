import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/theme/app_theme.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/sign_detail_screen.dart';
import 'package:signvoice/features/practice/domain/practice_repository.dart';
import 'package:signvoice/features/practice/presentation/practice_screen.dart';

import '../helpers/fakes.dart';

void main() {
  final yes = SignCatalogue.byId('yes')!;
  late FakeServiceFactory platform;
  late AppServices services;

  Future<void> pumpDetail(
    WidgetTester tester, {
    FakeServiceFactory? factory,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    platform = factory ?? FakeServiceFactory();
    services = await testServices(platform: platform);
    await tester.pumpWidget(
      AppScope(
        services: services,
        child: MaterialApp(
          theme: AppTheme.light,
          home: SignDetailScreen(sign: yes),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openPractice(WidgetTester tester) async {
    await tester.tap(find.text('Practise this sign'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Advances the round in 100 ms steps.
  Future<void> wait(WidgetTester tester, double seconds) async {
    for (var i = 0; i < (seconds * 10).round(); i++) {
      await tester.pump(PracticeScreen.tick);
    }
  }

  /// Sends frames that make the fake classifier fire.
  Future<void> sign(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      platform.source.emit(testFrame(i * 100));
    }
    await tester.pump();
    await tester.pump();
  }

  testWidgets('the detail page opens practice and shows the count', (
    tester,
  ) async {
    await pumpDetail(tester);
    expect(find.text('Not practised yet'), findsOneWidget);
    await openPractice(tester);
    expect(find.byType(PracticeScreen), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('signing the right sign in time is recognised and saved', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      factory: FakeServiceFactory(script: (_) => probs('yes')),
    );
    await openPractice(tester);
    await wait(tester, 3.2);
    expect(find.text('Sign "Yes" now'), findsOneWidget);

    await sign(tester);
    expect(find.text('Recognised'), findsOneWidget);
    expect(platform.device.vibrations, 1);
    final practice = services.practice as InMemoryPracticeRepository;
    expect(practice.attempts.single.success, isTrue);
    expect(await services.history.count(), 0);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Signed correctly once in practice'), findsOneWidget);
  });

  testWidgets('another sign is named, then time runs out with a tip', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      factory: FakeServiceFactory(script: (_) => probs('no')),
    );
    await openPractice(tester);
    await wait(tester, 3.2);
    await sign(tester);
    expect(find.textContaining('That looked like "No"'), findsOneWidget);

    await wait(tester, 10);
    expect(find.text('Not yet, try again'), findsOneWidget);
    expect(find.textContaining('Tip: ${yes.steps.first}'), findsOneWidget);
    final practice = services.practice as InMemoryPracticeRepository;
    expect(practice.attempts.single.success, isFalse);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(find.text('3'), findsOneWidget);
    await wait(tester, 14);
  });

  testWidgets('the browser preview says practice needs the phone', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      factory: FakeServiceFactory(supportsCamera: false),
    );
    await openPractice(tester);
    expect(find.text('Practice needs the phone'), findsOneWidget);
  });
}
