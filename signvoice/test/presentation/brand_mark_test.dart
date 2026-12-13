import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/core/theme/app_theme.dart';
import 'package:signvoice/core/widgets/brand_mark.dart';

void main() {
  Future<void> pumpMark(WidgetTester tester, ThemeData theme, double size) {
    return tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Center(child: BrandMark(size: size)),
        ),
      ),
    );
  }

  for (final (name, theme, color) in [
    ('teal on the light theme', AppTheme.light, AppColors.teal),
    ('yellow on the dark theme', AppTheme.dark, AppColors.yellow),
  ]) {
    testWidgets('the logo is $name', (tester) async {
      await pumpMark(tester, theme, 96);
      expect(find.byType(BrandMark), paints..path(color: color));
      expect(find.bySemanticsLabel('SignVoice logo'), findsOneWidget);
    });
  }

  testWidgets('the logo paints at the app bar size', (tester) async {
    await pumpMark(tester, AppTheme.light, 24);
    expect(tester.getSize(find.byType(BrandMark)), const Size.square(24));
    expect(tester.takeException(), isNull);
  });
}
