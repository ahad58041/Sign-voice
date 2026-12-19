/// The Home greeting and date line (plan 14.13). Plain Dart so it is
/// tested on the laptop; `intl` is not a dependency, so the date is
/// formatted here.
library;

const List<String> _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const List<String> _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// "Good morning" from 05:00 to 11:59, "Good afternoon" from 12:00 to
/// 16:59, "Good evening" otherwise, with ", [name]" when a name is stored.
String greetingFor(DateTime now, String name) {
  final hour = now.hour;
  final base = hour >= 5 && hour < 12
      ? 'Good morning'
      : hour >= 12 && hour < 17
      ? 'Good afternoon'
      : 'Good evening';
  final trimmed = name.trim();
  return trimmed.isEmpty ? base : '$base, $trimmed';
}

/// The date as "Friday, 12 December".
String longDate(DateTime date) =>
    '${_weekdays[date.weekday - 1]}, ${date.day} ${_months[date.month - 1]}';
