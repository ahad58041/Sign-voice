/// Day headings in History (plan 14.8) and relative times on the
/// dashboard (plan 14.10). Plain Dart, so the wording is unit-tested.
library;

const List<String> _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December',
];

/// "Today", "Yesterday" or a date such as "3 December 2026".
String dayLabel(DateTime time, DateTime now) {
  final day = DateTime(time.year, time.month, time.day);
  final today = DateTime(now.year, now.month, now.day);
  final days = today.difference(day).inHours ~/ 24;
  if (days == 0) return 'Today';
  if (days == 1) return 'Yesterday';
  return '${time.day} ${_months[time.month - 1]} ${time.year}';
}

/// "Just now", "5 min ago", "2 h ago", "Yesterday" or a date.
String relativeTime(DateTime time, DateTime now) {
  final age = now.difference(time);
  if (age.inMinutes < 1) return 'Just now';
  if (age.inHours < 1) return '${age.inMinutes} min ago';
  if (dayLabel(time, now) == 'Today') return '${age.inHours} h ago';
  return dayLabel(time, now);
}

/// Clock time such as "09:05".
String clockTime(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';
