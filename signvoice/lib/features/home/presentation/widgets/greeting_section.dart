import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Date line, heading and intro paragraph at the top of the dashboard.
class GreetingSection extends StatelessWidget {
  const GreetingSection({super.key, required this.userName});

  final String userName;

  static const List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> _months = [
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

  String _formatDate(DateTime date) {
    return '${_weekdays[date.weekday - 1]}, ${date.day} ${_months[date.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Task 2.5: style read from the global theme.
        Text(
          _formatDate(DateTime.now()).toUpperCase(),
          style: textTheme.labelMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        // Task 2.3: heading with a custom 24 / bold TextStyle.
        Text('Welcome back, $userName', style: AppTextStyles.heading),
        const SizedBox(height: AppSpacing.sm),
        // Task 2.4: paragraph with a custom 16 / regular TextStyle.
        const Text(
          'Point your camera at the person signing. SignVoice recognises the '
          'sign on your phone and speaks it aloud, even without internet.',
          style: AppTextStyles.paragraph,
        ),
      ],
    );
  }
}
