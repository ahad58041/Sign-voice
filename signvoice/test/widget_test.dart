import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/app.dart';

void main() {
  testWidgets('Home screen shows the app title', (tester) async {
    await tester.pumpWidget(const SignVoiceApp());

    expect(find.text('SignVoice'), findsOneWidget);
  });
}
