import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';

/// Tips for signing so the camera can follow the hands: light, distance,
/// background, pace and where to put the phone.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  /// Pushes the help page.
  static Future<void> open(BuildContext context) {
    return Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const HelpScreen()));
  }

  static const List<_Tip> _tips = [
    _Tip(
      icon: Icons.light_mode_outlined,
      title: 'Face the light',
      text:
          'Stand facing a window or lamp so your hands are lit from the '
          'front, not from behind.',
    ),
    _Tip(
      icon: Icons.straighten_rounded,
      title: 'Step back a little',
      text:
          'Stay half a metre to one and a half metres from the phone, so '
          'your head, shoulders and both hands are in view.',
    ),
    _Tip(
      icon: Icons.wallpaper_outlined,
      title: 'Use a plain background',
      text:
          'A plain wall behind you helps the camera find your hands '
          'quickly.',
    ),
    _Tip(
      icon: Icons.pan_tool_outlined,
      title: 'Pause between signs',
      text:
          'Sign at a natural speed and rest your hands at your sides '
          'between signs.',
    ),
    _Tip(
      icon: Icons.phone_android_rounded,
      title: 'Keep the phone still',
      text:
          'Prop the phone on a stand or against something at chest height '
          'instead of holding it.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('How to sign clearly')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.xl,
            AppSpacing.screen,
            AppSpacing.xxxl,
          ),
          children: [
            Text(
              'SignVoice follows points on your hands and shoulders. These '
              'five habits make that much more reliable.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.xl),
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < _tips.length; i++) ...[
                    if (i > 0) const Divider(indent: 72),
                    _TipTile(tip: _tips[i]),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Data for one tip.
class _Tip {
  const _Tip({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;
}

/// One tip row with an icon tile.
class _TipTile extends StatelessWidget {
  const _TipTile({required this.tip});

  final _Tip tip;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ListTile(
      leading: SizedBox.square(
        dimension: 40,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Icon(tip.icon, size: 22, color: colors.onPrimaryContainer),
        ),
      ),
      title: Text(tip.title),
      subtitle: Text(tip.text),
    );
  }
}
