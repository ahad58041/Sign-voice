import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/theme/app_theme.dart';
import 'package:signvoice/core/widgets/folder_card.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/library_screen.dart';
import 'package:signvoice/features/library/presentation/sign_detail_screen.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_row.dart';

import '../helpers/fakes.dart';

/// The folder Signs tab of plan 14.14.
void main() {
  Future<void> pumpSigns(
    WidgetTester tester, {
    Size size = const Size(412, 763),
    double textScale = 1,
    SignCategory? category,
    VoidCallback? onShowAll,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      AppScope(
        services: await testServices(),
        child: MaterialApp(
          theme: AppTheme.light,
          home: LibraryScreen(
            category: category,
            onShowAll: onShowAll ?? () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('every sign is a folder, and all fit on one screen', (
    tester,
  ) async {
    await pumpSigns(tester);
    expect(find.byType(FolderCard), findsNWidgets(SignCatalogue.length));
    for (final sign in SignCatalogue.all) {
      expect(find.text(sign.displayText).hitTestable(), findsOneWidget);
    }
  });

  testWidgets('the tabs step left, middle, right and start again', (
    tester,
  ) async {
    await pumpSigns(tester);
    double x(String text) => tester.getCenter(find.text(text)).dx;
    expect(x('Hello'), lessThan(x('Thank you')));
    expect(x('Thank you'), lessThan(x('Please')));
    expect(x('Bye'), x('Hello'));
  });

  testWidgets('tapping the folder body, not only the tab, opens the sign', (
    tester,
  ) async {
    await pumpSigns(tester);
    final folder = tester.getRect(find.byType(FolderCard).first);
    // Below the tab on the right, above the next folder's tab.
    await tester.tapAt(Offset(folder.right - 30, folder.top + 60));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SignDetailScreen>(find.byType(SignDetailScreen)).sign.id,
      'hello',
    );
  });

  testWidgets('one category shows its signs and a way back to all', (
    tester,
  ) async {
    var all = 0;
    await pumpSigns(
      tester,
      category: SignCategory.greetings,
      onShowAll: () => all++,
    );
    expect(find.text('Greetings'), findsOneWidget);
    expect(find.text('Water'), findsNothing);
    await tester.tap(find.text('All signs'));
    expect(all, 1);
  });

  testWidgets('large text turns the folders into a list without overflow', (
    tester,
  ) async {
    await pumpSigns(tester, size: const Size(360, 640), textScale: 2);
    expect(find.byType(FolderCard), findsNothing);
    expect(find.byType(SignRow), findsWidgets);
    await tester.scrollUntilVisible(find.text('Sick'), 200);
    expect(find.text('Sick'), findsOneWidget);
  });
}
