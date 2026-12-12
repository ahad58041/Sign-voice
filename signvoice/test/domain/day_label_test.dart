import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/features/history/domain/day_label.dart';

void main() {
  final now = DateTime(2026, 12, 6, 14, 30);

  test('day labels', () {
    expect(dayLabel(DateTime(2026, 12, 6, 0, 1), now), 'Today');
    expect(dayLabel(DateTime(2026, 12, 5, 23, 59), now), 'Yesterday');
    expect(dayLabel(DateTime(2026, 12, 3, 9), now), '3 December 2026');
    expect(dayLabel(DateTime(2025, 1, 31), now), '31 January 2025');
  });

  test('relative times', () {
    expect(relativeTime(now, now), 'Just now');
    expect(
      relativeTime(now.subtract(const Duration(minutes: 5)), now),
      '5 min ago',
    );
    expect(
      relativeTime(now.subtract(const Duration(hours: 2)), now),
      '2 h ago',
    );
    expect(relativeTime(DateTime(2026, 12, 5, 20), now), 'Yesterday');
  });

  test('clock time pads to two digits', () {
    expect(clockTime(DateTime(2026, 1, 1, 9, 5)), '09:05');
  });
}
