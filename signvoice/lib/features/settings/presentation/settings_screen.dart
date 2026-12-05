import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_info.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/widgets/brand_mark.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/settings/presentation/help_screen.dart';

/// Settings tab: recognition facts, help, privacy and about.
///
/// Voice, vibration and camera preferences (plan 14.9) are added here when
/// the features they control exist; nothing is shown that does not work.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showLicences(BuildContext context) {
    showLicensePage(
      context: context,
      applicationName: AppInfo.name,
      applicationVersion: AppInfo.version,
      applicationIcon: const Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: BrandMark(size: 56),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.md,
          AppSpacing.screen,
          AppSpacing.xxxl,
        ),
        children: [
          _Group(
            title: 'Recognition',
            children: [
              const ListTile(
                leading: Icon(Icons.sign_language_outlined),
                title: Text('Sign language'),
                subtitle: Text('American Sign Language (ASL)'),
              ),
              ListTile(
                leading: const Icon(Icons.format_list_bulleted_rounded),
                title: const Text('Vocabulary'),
                subtitle: Text(
                  '${SignCatalogue.length} signs, recognised one at a time',
                ),
              ),
            ],
          ),
          _Group(
            title: 'Help',
            children: [
              ListTile(
                leading: const Icon(Icons.help_outline_rounded),
                title: const Text('How to sign clearly'),
                subtitle: const Text('Light, distance and background'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => HelpScreen.open(context),
              ),
            ],
          ),
          const _Group(
            title: 'Privacy',
            children: [
              ListTile(
                leading: Icon(Icons.lock_outline_rounded),
                title: Text('Everything stays on this phone'),
                subtitle: Text(
                  'No account and no internet connection. Camera frames are '
                  'processed on the phone and never saved or uploaded.',
                ),
              ),
            ],
          ),
          _Group(
            title: 'About',
            children: [
              const ListTile(
                leading: Icon(Icons.info_outline_rounded),
                title: Text('Version'),
                subtitle: Text(AppInfo.version),
              ),
              const ListTile(
                leading: Icon(Icons.school_outlined),
                title: Text('Made by'),
                subtitle: Text(
                  '${AppInfo.team}\n${AppInfo.course}\n${AppInfo.institution}',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Open-source licences'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _showLicences(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A titled card of list tiles with dividers between them.
class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.xs,
              bottom: AppSpacing.sm,
            ),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: Theme.of(context).colorScheme.primary),
              ),
            ),
          ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const Divider(indent: 56),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
