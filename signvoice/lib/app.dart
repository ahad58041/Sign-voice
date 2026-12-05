import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_info.dart';
import 'package:signvoice/core/theme/app_theme.dart';
import 'package:signvoice/features/shell/presentation/app_shell.dart';

/// Root widget: the theme and the tab shell.
class SignVoiceApp extends StatelessWidget {
  const SignVoiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AppShell(),
    );
  }
}
