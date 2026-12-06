import 'package:flutter/material.dart';

import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/constants/app_info.dart';
import 'package:signvoice/core/theme/app_theme.dart';
import 'package:signvoice/features/onboarding/presentation/onboarding_screen.dart';
import 'package:signvoice/features/shell/presentation/app_shell.dart';

/// Root widget: the services, the theme, and onboarding on first launch
/// or the tab shell after it (plan 14.2).
class SignVoiceApp extends StatelessWidget {
  const SignVoiceApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: services,
      child: MaterialApp(
        title: AppInfo.name,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: ListenableBuilder(
          listenable: services.settings,
          builder: (context, _) => services.settings.onboardingDone
              ? const AppShell()
              : const OnboardingScreen(),
        ),
      ),
    );
  }
}
