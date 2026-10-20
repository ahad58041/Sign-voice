import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../data/home_content.dart';
import 'widgets/greeting_section.dart';
import 'widgets/learning_progress_card.dart';
import 'widgets/live_translation_card.dart';
import 'widgets/quick_actions_row.dart';
import 'widgets/recent_translations_list.dart';
import 'widgets/section_header.dart';
import 'widgets/sign_category_card.dart';
import 'widgets/stats_row.dart';

/// Main dashboard of SignVoice.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 68,
        leading: const Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.screen,
            right: AppSpacing.md,
          ),
          child: _LogoMark(),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('SignVoice'),
            Text(
              'Sign to speech, on your device',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.onDarkMuted,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _showComingSoon(context, 'Notifications'),
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const Padding(
            padding: EdgeInsets.only(right: AppSpacing.lg, left: AppSpacing.xs),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primaryDark,
              child: Text(
                'AM',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.xxl,
            AppSpacing.screen,
            AppSpacing.xxxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const GreetingSection(userName: 'Abdul'),
              const SizedBox(height: AppSpacing.xxl),
              LiveTranslationCard(
                onStart: () => _showComingSoon(context, 'Live translation'),
              ),
              const SizedBox(height: AppSpacing.xxl),
              const StatsRow(stats: HomeContent.stats),
              const SizedBox(height: AppSpacing.xxl),
              const SectionHeader(title: 'Quick actions'),
              const SizedBox(height: AppSpacing.md),
              QuickActionsRow(
                actions: HomeContent.quickActions,
                onSelected: (action) => _showComingSoon(context, action.label),
              ),
              const SizedBox(height: AppSpacing.xxl),
              const SectionHeader(title: 'Keep learning'),
              const SizedBox(height: AppSpacing.md),
              LearningProgressCard(
                setName: 'Greetings',
                practised: 8,
                total: 12,
                onContinue: () => _showComingSoon(context, 'Practice mode'),
              ),
              const SizedBox(height: AppSpacing.xxl),
              SectionHeader(
                title: 'Sign library',
                actionLabel: 'See all',
                onAction: () => _showComingSoon(context, 'Sign library'),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  for (var i = 0; i < HomeContent.categories.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: SignCategoryCard(
                        category: HomeContent.categories[i],
                        onTap: () => _showComingSoon(
                          context,
                          HomeContent.categories[i].title,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),
              SectionHeader(
                title: 'Recent translations',
                actionLabel: 'History',
                onAction: () => _showComingSoon(context, 'History'),
              ),
              const SizedBox(height: AppSpacing.sm),
              RecentTranslationsList(
                items: HomeContent.recentTranslations,
                onReplay: (item) => _showComingSoon(context, 'Voice replay'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$feature arrives in the next milestone.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}

/// Square brand mark shown in the AppBar.
class _LogoMark extends StatelessWidget {
  const _LogoMark();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: const Icon(
          Icons.sign_language_rounded,
          color: AppColors.primary,
          size: 22,
          semanticLabel: 'SignVoice logo',
        ),
      ),
    );
  }
}
