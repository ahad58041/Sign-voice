import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';

/// Static dashboard content for the UI milestone.
///
/// These values are placeholders until the recognition engine and the local
/// Room/SQLite history are connected in a later milestone.
class StatItem {
  const StatItem({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;
}

class QuickAction {
  const QuickAction({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

class SignCategory {
  const SignCategory({
    required this.title,
    required this.signCount,
    required this.imagePath,
    required this.imageLabel,
  });

  final String title;
  final int signCount;
  final String imagePath;
  final String imageLabel;
}

class RecentTranslation {
  const RecentTranslation({
    required this.phrase,
    required this.category,
    required this.timeAgo,
  });

  final String phrase;
  final String category;
  final String timeAgo;
}

abstract final class HomeContent {
  static const List<StatItem> stats = [
    StatItem(
      icon: Icons.sign_language_outlined,
      value: '50',
      label: 'Signs supported',
    ),
    StatItem(
      icon: Icons.record_voice_over_outlined,
      value: '126',
      label: 'Phrases spoken',
    ),
    StatItem(icon: Icons.bolt_outlined, value: '0.8 s', label: 'Avg. response'),
  ];

  static const List<QuickAction> quickActions = [
    QuickAction(icon: Icons.videocam_outlined, label: 'Translate'),
    QuickAction(icon: Icons.menu_book_outlined, label: 'Sign library'),
    QuickAction(icon: Icons.history_rounded, label: 'History'),
    QuickAction(icon: Icons.tune_rounded, label: 'Voice'),
  ];

  static const List<SignCategory> categories = [
    SignCategory(
      title: 'Fingerspelling',
      signCount: 26,
      imagePath: AppAssets.categoryFingerspelling,
      imageLabel: 'Two people fingerspelling a word with raised hands',
    ),
    SignCategory(
      title: 'Everyday needs',
      signCount: 24,
      imagePath: AppAssets.categoryEveryday,
      imageLabel: 'An open hand reaching towards the camera',
    ),
  ];

  static const List<RecentTranslation> recentTranslations = [
    RecentTranslation(
      phrase: 'Where is the pharmacy?',
      category: 'Everyday needs',
      timeAgo: '2 min ago',
    ),
    RecentTranslation(
      phrase: 'Thank you for your help',
      category: 'Greetings',
      timeAgo: '18 min ago',
    ),
    RecentTranslation(
      phrase: 'I need a doctor',
      category: 'Emergency',
      timeAgo: '1 h ago',
    ),
  ];
}
