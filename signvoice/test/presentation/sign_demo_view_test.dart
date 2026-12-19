import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/core/theme/app_theme.dart';
import 'package:signvoice/features/library/domain/sign_demo.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_clip_player.dart';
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
  theme: AppTheme.light,
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    // As on the sign page: inside a scrolling list.
    child: Scaffold(
      body: ListView(
        children: [
          SignDemoView(signId: 'hello', demo: _demo(), signName: 'Hello'),
        ],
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
  SignClipPlayer player(WidgetTester tester) =>
      tester.widget(find.byType(SignClipPlayer));

  testWidgets('plays by default; Pause stops her and Slow starts again', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(_host());
    await tester.pump(const Duration(milliseconds: 300));

    expect(player(tester).playing, isTrue);
    expect(
      find.bySemanticsLabel(RegExp('signer making the sign Hello')),
      findsOneWidget,
    );

    await tester.tap(find.text('Pause'));
    await tester.pump();
    expect(player(tester).playing, isFalse);

    await tester.tap(find.text('Slow'));
    await tester.pump();
    expect(player(tester).playing, isTrue);
    expect(player(tester).speed, SignDemoView.slowSpeed);
  });

  testWidgets('the clip plays the sign at the chosen speed', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_host());
    await tester.pump(const Duration(milliseconds: 100));
    expect(player(tester).asset, 'assets/signs/hello_v00.webp');
    // Rendered at twice the recording's 30 fps; slow by default.
    expect(player(tester).fps, 60);
    expect(player(tester).speed, SignDemoView.slowSpeed);
    expect(player(tester).playing, isTrue);

    await tester.tap(find.text('Normal'));
    await tester.pump();
    expect(player(tester).speed, SignDemoView.normalSpeed);
  });

  testWidgets('reduced motion starts paused on the key frame', (tester) async {
    _phone(tester);
    await tester.pumpWidget(_host(reduceMotion: true));
    await tester.pumpAndSettle();

    expect(player(tester).playing, isFalse);
    // The hand moves furthest in the last recorded frame (11), rendered 22.
    expect(player(tester).stillFrame, 22);
  });

  testWidgets('the controls are readable and large enough', (tester) async {
    _phone(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host());
    await tester.pump(const Duration(milliseconds: 100));

    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('Turn goes round by quarters and back to the front', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(_host());
    await tester.pump(const Duration(milliseconds: 100));
    for (final view in ['03', '06', '09', '00']) {
      await tester.tap(find.text('Turn'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(player(tester).asset, 'assets/signs/hello_v$view.webp');
    }
  });

  testWidgets('dragging turns the signer round and back to the front', (
    tester,
  ) async {
    _phone(tester);
    await tester.pumpWidget(_host());
    await tester.pump(const Duration(milliseconds: 100));
    String asset() =>
        tester.widget<SignClipPlayer>(find.byType(SignClipPlayer)).asset;
    final stage = find.byType(AspectRatio);
    final width = tester.getSize(stage).width;

    // Three views to the left: drag left by three eighths of the stage.
    await tester.drag(stage, Offset(-width * 3 / 8, 0));
    await tester.pump(const Duration(milliseconds: 100));
    expect(asset(), 'assets/signs/hello_v03.webp');

    // Right past the front wraps round to the last views.
    await tester.drag(stage, Offset(width * 5 / 8, 0));
    await tester.pump(const Duration(milliseconds: 100));
    expect(asset(), 'assets/signs/hello_v10.webp');

    await tester.drag(stage, Offset(-width / 4, 0));
    await tester.pump(const Duration(milliseconds: 100));
    final centre = tester.getCenter(stage);
    await tester.tapAt(centre);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(centre);
    await tester.pump(const Duration(milliseconds: 400));
    expect(asset(), 'assets/signs/hello_v00.webp');
  });
}
