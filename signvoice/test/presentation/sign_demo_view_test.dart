import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/features/library/domain/sign_demo.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_demo_view.dart';

SignDemo _demo() {
  final pose = [for (var i = 0; i < 11; i++) (x: 0.0, y: i / 10)];
  return SignDemo(
    fps: 30,
    frames: [
      for (var f = 0; f < 12; f++)
        SignDemoFrame(
          pose: pose,
          right: [for (var i = 0; i < 21; i++) (x: f / 20, y: -0.2)],
        ),
    ],
  );
}

Widget _host({bool reduceMotion = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Scaffold(
      body: SignDemoView(demo: _demo(), signName: 'Hello'),
    ),
  ),
);

void main() {
  testWidgets('plays by default and the button pauses and resumes', (
    tester,
  ) async {
    await tester.pumpWidget(_host());
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byTooltip('Pause the drawing'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('making the sign Hello')),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Pause the drawing'));
    await tester.pump();
    expect(find.byTooltip('Play the drawing'), findsOneWidget);

    await tester.tap(find.byTooltip('Play the drawing'));
    await tester.pump();
    expect(find.byTooltip('Pause the drawing'), findsOneWidget);
  });

  testWidgets('reduced motion starts paused on the key frame', (tester) async {
    await tester.pumpWidget(_host(reduceMotion: true));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Play the drawing'), findsOneWidget);
  });
}
