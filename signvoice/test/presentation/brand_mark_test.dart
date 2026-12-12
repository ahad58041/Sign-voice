import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/core/theme/app_palette.dart';
import 'package:signvoice/core/theme/app_theme.dart';
import 'package:signvoice/core/widgets/brand_mark.dart';

void main() {
  Future<void> pumpMark(WidgetTester tester, ThemeData theme) {
    return tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(body: Center(child: BrandMark(size: 56))),
      ),
    );
  }

  Color tileColour(WidgetTester tester) {
    final box = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(BrandMark),
        matching: find.byType(DecoratedBox),
      ),
    );
    return (box.decoration as BoxDecoration).color!;
  }

  testWidgets('the light mark is the launcher icon: hero ink tile', (
    tester,
  ) async {
    await pumpMark(tester, AppTheme.light);

    expect(tileColour(tester), AppPalette.light.hero);
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('SignVoice logo'), findsOneWidget);
  });

  testWidgets('the dark mark uses the bone hero tile', (tester) async {
    await pumpMark(tester, AppTheme.dark);

    expect(tileColour(tester), AppPalette.dark.hero);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the mark paints at the app bar size', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: Center(child: BrandMark(size: 24))),
      ),
    );

    expect(tester.getSize(find.byType(BrandMark)), const Size.square(24));
    expect(tester.takeException(), isNull);
  });
}
