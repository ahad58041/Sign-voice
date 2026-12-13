import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/features/library/domain/sign_catalogue.dart';

void main() {
  group('SignCatalogue', () {
    test('holds the 8 signs in model label order (plan 12.0)', () {
      expect(SignCatalogue.all.map((sign) => sign.id), [
        'hello',
        'thank_you',
        'please',
        'yes',
        'no',
        'water',
        'bye',
        'sick',
      ]);
      expect(SignCatalogue.length, 8);
    });

    test('ids are unique, snake case, and never the reserved "none"', () {
      final ids = SignCatalogue.all.map((sign) => sign.id).toList();
      expect(ids.toSet().length, ids.length);
      for (final id in ids) {
        expect(id, matches(RegExp(r'^[a-z]+(_[a-z]+)*$')));
        expect(id, isNot('none'));
      }
    });

    test('every category keeps at least 3 signs', () {
      for (final category in SignCategory.values) {
        expect(
          SignCatalogue.inCategory(category).length,
          greaterThanOrEqualTo(3),
          reason: category.label,
        );
      }
    });

    test('at least one two-handed sign stays in the set', () {
      expect(SignCatalogue.all.where((sign) => sign.hands == 2), isNotEmpty);
    });

    test('every sign has text, a description and steps', () {
      for (final sign in SignCatalogue.all) {
        expect(sign.displayText, isNotEmpty, reason: sign.id);
        expect(sign.spokenText, isNotEmpty, reason: sign.id);
        expect(sign.handshape, isNotEmpty, reason: sign.id);
        expect(sign.location, isNotEmpty, reason: sign.id);
        expect(sign.movement, isNotEmpty, reason: sign.id);
        expect(sign.steps, isNotEmpty, reason: sign.id);
      }
    });

    test('every sign has two or three short steps', () {
      for (final sign in SignCatalogue.all) {
        expect(sign.steps.length, inInclusiveRange(2, 3), reason: sign.id);
        for (final step in sign.steps) {
          expect(step.text.length, lessThanOrEqualTo(36), reason: step.text);
        }
      }
    });

    test('Sick is shown as "Sick" and spoken as a full phrase', () {
      final sick = SignCatalogue.all.firstWhere((sign) => sign.id == 'sick');
      expect(sick.displayText, 'Sick');
      expect(sick.spokenText, 'I feel sick');
    });

    test('sign of the day is stable within a day and changes the next', () {
      final morning = SignCatalogue.signOfTheDay(DateTime(2026, 12, 5, 8));
      final evening = SignCatalogue.signOfTheDay(DateTime(2026, 12, 5, 22));
      final tomorrow = SignCatalogue.signOfTheDay(DateTime(2026, 12, 6, 8));
      expect(evening, same(morning));
      expect(tomorrow, isNot(same(morning)));
    });
  });

  group('SignEntry', () {
    SignEntry byId(String id) =>
        SignCatalogue.all.firstWhere((sign) => sign.id == id);

    test('monogram uses the first letter of up to two words', () {
      expect(byId('hello').monogram, 'H');
      expect(byId('thank_you').monogram, 'TY');
    });

    test('hands label', () {
      expect(byId('hello').handsLabel, 'One hand');
      expect(byId('sick').handsLabel, 'Two hands');
    });
  });
}
