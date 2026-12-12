import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:signvoice/core/theme/app_colors.dart';

/// Scaffold of the screens that sit on the camera (live translation and
/// practice): dark ink in both themes, with light status bar icons.
///
/// These screens have no app bar, so without the [AnnotatedRegion] the dark
/// icons set by the light theme's app bars would stay over the black camera
/// view (plan 14.13, rule 7).
class CameraScaffold extends StatelessWidget {
  const CameraScaffold({super.key, required this.body});

  final Widget body;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(backgroundColor: AppColors.ink, body: body),
    );
  }
}
