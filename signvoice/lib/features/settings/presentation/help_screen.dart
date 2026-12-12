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
      text: 'Light from the front, not behind you.',
    ),
    _Tip(
      icon: Icons.straighten_rounded,
      title: 'Step back a little',
      text: '0.5 to 1.5 m away, shoulders in view.',
    ),
    _Tip(
      icon: Icons.wallpaper_outlined,
      title: 'Use a plain background',
      text: 'A plain wall works best.',
    ),
    _Tip(
      icon: Icons.pan_tool_outlined,
      title: 'Pause between signs',
      text: 'Rest your hands between signs.',
    ),
    _Tip(
      icon: Icons.phone_android_rounded,
      title: 'Keep the phone still',
      text: 'Prop it up at chest height.',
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
