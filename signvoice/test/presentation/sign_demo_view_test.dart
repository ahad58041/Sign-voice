import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/features/library/domain/sign_demo.dart';
import 'package:signvoice/features/library/presentation/widgets/avatar_painter.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_demo_view.dart';

SignDemo _demo() {
  final pose = [for (var i = 0; i < 11; i++) (x: 0.0, y: i / 10, z: 0.0)];
  return SignDemo(
    fps: 30,
    frames: [
      for (var f = 0; f < 12; f++)
        SignDemoFrame(
          pose: pose,
          right: [for (var i = 0; i < 21; i++) (x: f / 20, y: -0.2, z: 0.3)],
        ),
    ],
  );
}

Widget _host({bool reduceMotion = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    // As on the sign page: inside a scrolling list.
    child: Scaffold(
      body: ListView(
        children: [SignDemoView(demo: _demo(), signName: 'Hello')],
      ),
    ),
  ),
);

/// A Galaxy A15-sized screen (412 x 915 dp), as in the plan's browser check.
void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1236, 2745);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('plays by default and the button pauses and resumes', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(_host());
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byTooltip('Pause the signer'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('signer making the sign Hello')),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Pause the signer'));
    await tester.pump();
    expect(find.byTooltip('Play the signer'), findsOneWidget);

    await tester.tap(find.byTooltip('Play the signer'));
    await tester.pump();
    expect(find.byTooltip('Pause the signer'), findsOneWidget);
  });

  testWidgets('speed switches between slow and normal', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_host());
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('Normal'));
    await tester.pump();
    final normal = tester.widget<SegmentedButton<bool>>(
      find.byType(SegmentedButton<bool>),
    );
    expect(normal.selected, {false});
    expect(find.byTooltip('Pause the signer'), findsOneWidget);
  });

  testWidgets('dragging turns the signer and double-tap resets', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(_host(reduceMotion: true));
    await tester.pumpAndSettle();
    AvatarPainter painter() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<AvatarPainter>()
        .single;

    expect(painter().yaw, AvatarPainter.defaultYaw);
    await tester.drag(find.byType(AspectRatio), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(painter().yaw, lessThan(AvatarPainter.defaultYaw));

    final centre = tester.getCenter(find.byType(AspectRatio));
    await tester.tapAt(centre);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(centre);
    await tester.pumpAndSettle();
    expect(painter().yaw, AvatarPainter.defaultYaw);

    // The turn button does the same.
    await tester.drag(find.byType(AspectRatio), const Offset(150, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Face the signer'));
    await tester.pumpAndSettle();
    expect(painter().yaw, AvatarPainter.defaultYaw);
  });

  testWidgets('reduced motion starts paused on the key frame', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_host(reduceMotion: true));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Play the signer'), findsOneWidget);
  });
}
