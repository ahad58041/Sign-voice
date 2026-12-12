import 'package:flutter_test/flutter_test.dart';

import 'package:signvoice/features/home/domain/greeting.dart';

void main() {
  DateTime at(int hour, int minute) => DateTime(2026, 12, 12, hour, minute);

  test('the greeting changes at 05:00, 12:00 and 17:00', () {
    expect(greetingFor(at(4, 59), ''), 'Good evening');
    expect(greetingFor(at(5, 0), ''), 'Good morning');
    expect(greetingFor(at(11, 59), ''), 'Good morning');
    expect(greetingFor(at(12, 0), ''), 'Good afternoon');
    expect(greetingFor(at(16, 59), ''), 'Good afternoon');
    expect(greetingFor(at(17, 0), ''), 'Good evening');
    expect(greetingFor(at(0, 0), ''), 'Good evening');
  });

  test('a stored name is added, a blank one is not', () {
    expect(greetingFor(at(9, 0), 'Ahad'), 'Good morning, Ahad');
    expect(greetingFor(at(9, 0), '  Ahad '), 'Good morning, Ahad');
    expect(greetingFor(at(9, 0), '   '), 'Good morning');
  });

  test('the date reads as weekday, day and month', () {
    expect(longDate(DateTime(2026, 12, 12)), 'Saturday, 12 December');
    expect(longDate(DateTime(2027, 1, 4)), 'Monday, 4 January');
    expect(longDate(DateTime(2026, 3, 1)), 'Sunday, 1 March');
  });
}
