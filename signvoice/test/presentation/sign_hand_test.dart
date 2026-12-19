import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_hand.dart';

void main() {
  test('every catalogue sign has a drawn handshape', () {
    for (final sign in SignCatalogue.all) {
      expect(SignHand.hasShape(sign.id), isTrue, reason: sign.id);
    }
  });

  testWidgets('every sign hand paints without errors', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Wrap(
          children: [
            for (final sign in SignCatalogue.all)
              SizedBox(
                width: 120,
                height: 140,
                child: ClipRect(child: SignHand(signId: sign.id)),
              ),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(SignHand), findsNWidgets(SignCatalogue.all.length));
  });
}
