import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/core/widgets/brand_mark.dart';
import 'package:signvoice/features/splash/presentation/splash_gate.dart';

void main() {
  Widget host({required bool still}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: still),
      child: const SplashGate(child: Text('Home')),
    ),
  );

  testWidgets('shows the logo, then the app in under a second', (tester) async {
    await tester.pumpWidget(host(still: false));
    expect(find.byType(BrandMark), findsOneWidget);
    expect(find.text('Home'), findsNothing);

    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Home'), findsOneWidget);
    expect(find.byType(BrandMark), findsNothing);
    expect(SplashGate.length, lessThan(const Duration(seconds: 1)));
  });

  testWidgets('opens the app at once with reduced motion', (tester) async {
    await tester.pumpWidget(host(still: true));
    expect(find.text('Home'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
