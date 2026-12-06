import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/services/tts_service.dart';
import 'package:signvoice/core/theme/app_theme.dart';
import 'package:signvoice/features/history/domain/history_repository.dart';
import 'package:signvoice/features/history/domain/translation_record.dart';
import 'package:signvoice/features/history/presentation/history_screen.dart';

import '../helpers/fakes.dart';

void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day, 0, 30);

  List<TranslationRecord> records() => [
    TranslationRecord(
      id: 1,
      signId: 'hello',
      phrase: 'Hello',
      confidence: 0.9,
      createdAt: today.subtract(const Duration(days: 1)),
    ),
    TranslationRecord(
      id: 2,
      signId: 'water',
      phrase: 'Water',
      confidence: 0.9,
      createdAt: today,
    ),
  ];

  Future<AppServices> pumpHistory(
    WidgetTester tester, {
    HistoryRepository? history,
    Map<String, Object> prefs = const {},
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final services = await testServices(history: history, prefs: prefs);
    await tester.pumpWidget(
      AppScope(
        services: services,
        child: MaterialApp(theme: AppTheme.light, home: const HistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();
    return services;
  }

  testWidgets('groups phrases by day, newest first', (tester) async {
    await pumpHistory(tester, history: InMemoryHistoryRepository(records()));
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    final water = tester.getTopLeft(find.text('Water')).dy;
    final hello = tester.getTopLeft(find.text('Hello')).dy;
    expect(water, lessThan(hello));
  });

  testWidgets('tapping a phrase speaks the catalogue text', (tester) async {
    final services = await pumpHistory(
      tester,
      history: InMemoryHistoryRepository(records()),
    );
    await tester.tap(find.byTooltip('Say "Water" again'));
    await tester.pump();
    expect((services.tts as SilentTtsService).spoken, ['Water']);
  });

  testWidgets('delete with undo', (tester) async {
    final history = InMemoryHistoryRepository(records());
    await pumpHistory(tester, history: history);

    await tester.tap(find.byTooltip('Delete "Hello"'));
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsNothing);
    expect(await history.count(), 1);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsOneWidget);
    expect(await history.count(), 2);
  });

  testWidgets('swipe deletes a phrase', (tester) async {
    final history = InMemoryHistoryRepository(records());
    await pumpHistory(tester, history: history);
    await tester.drag(find.text('Water'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(await history.count(), 1);
  });

  testWidgets('clear all asks first', (tester) async {
    final history = InMemoryHistoryRepository(records());
    await pumpHistory(tester, history: history);

    await tester.tap(find.byTooltip('Clear all history'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await history.count(), 2);

    await tester.tap(find.byTooltip('Clear all history'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Clear all'));
    await tester.pumpAndSettle();
    expect(await history.count(), 0);
    expect(find.text('No translations yet'), findsOneWidget);
  });

  testWidgets('history off says so and links to the setting', (tester) async {
    final services = await pumpHistory(tester, prefs: {'save_history': false});
    expect(find.text('History is off'), findsOneWidget);
    await tester.tap(find.text('Turn history on'));
    await tester.pumpAndSettle();
    expect(services.settings.saveHistory, isTrue);
    expect(find.text('No translations yet'), findsOneWidget);
  });

  testWidgets('a database error shows the error state', (tester) async {
    final history = InMemoryHistoryRepository()
      ..failWith = StateError('disk full');
    await pumpHistory(tester, history: history);
    expect(find.text('History could not be opened'), findsOneWidget);

    history.failWith = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No translations yet'), findsOneWidget);
  });

  testWidgets('meets the accessibility guidelines', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpHistory(tester, history: InMemoryHistoryRepository(records()));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });
}
