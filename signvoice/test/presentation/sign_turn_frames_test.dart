import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/features/library/data/sign_demo_assets.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_turn_frames.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('every sign has one turn picture per view', (tester) async {
    await tester.runAsync(() async {
      final turn = await SignTurnFrames.load(
        rootBundle,
        SignDemoAssets.turn('bye'),
      );
      expect(turn.frames, hasLength(SignDemoAssets.views));
      expect(turn.frames.first.width, greaterThan(0));
      turn.dispose();
    });
  });
}
