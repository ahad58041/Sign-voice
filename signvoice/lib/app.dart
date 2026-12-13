import 'package:flutter/material.dart';

import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/constants/app_info.dart';
import 'package:signvoice/core/services/settings_store.dart';
import 'package:signvoice/core/theme/app_theme.dart';
import 'package:signvoice/features/onboarding/presentation/onboarding_screen.dart';
import 'package:signvoice/features/shell/presentation/app_shell.dart';
import 'package:signvoice/features/splash/presentation/splash_gate.dart';

/// Root widget: the services, the light and dark themes, the splash, and
/// onboarding on first launch or the tab shell after it (plan 14.2, 14.14).
class SignVoiceApp extends StatelessWidget {
  const SignVoiceApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: services,
      child: ValueListenableBuilder<Appearance>(
        valueListenable: services.settings.appearanceListenable,
        builder: (context, appearance, home) => MaterialApp(
          title: AppInfo.name,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: switch (appearance) {
            Appearance.system => ThemeMode.system,
            Appearance.light => ThemeMode.light,
            Appearance.dark => ThemeMode.dark,
          },
          home: home,
        ),
        child: SplashGate(
          child: ListenableBuilder(
            listenable: services.settings,
            builder: (context, _) => services.settings.onboardingDone
                ? const AppShell()
                : const OnboardingScreen(),
          ),
        ),
      ),
    );
  }
}
