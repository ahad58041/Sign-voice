import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/constants/app_info.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/services/settings_store.dart';
import 'package:signvoice/core/widgets/brand_mark.dart';
import 'package:signvoice/features/capture/presentation/landmark_spike_screen.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/recognition/domain/landmarker_settings.dart';
import 'package:signvoice/features/recognition/domain/model_assets.dart';
import 'package:signvoice/features/recognition/domain/prediction_stabiliser.dart';
import 'package:signvoice/features/settings/presentation/help_screen.dart';

/// Settings tab (plan 14.9): speech, recognition and history preferences,
/// help, privacy and about. Every switch is saved at once.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.onOpenLibrary});

  /// Switches to the Library tab; the vocabulary row is a link when set.
  final VoidCallback? onOpenLibrary;

  /// Developer tools show only in debug builds, or in a profile or release
  /// build made with `--dart-define=SIGNVOICE_CAPTURE=true` (plan 11.1).
  static const bool showDeveloperTools =
      kDebugMode || bool.fromEnvironment('SIGNVOICE_CAPTURE');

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
    final services = AppScope.of(context);
    final settings = services.settings;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            AppSpacing.md,
            AppSpacing.screen,
            AppSpacing.xxxl,
          ),
          children: [
            _Group(
              title: 'Appearance',
              children: [
                ListTile(
                  leading: const Icon(Icons.contrast_rounded),
                  title: const Text('Theme'),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: SegmentedButton<Appearance>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: Appearance.system,
                          label: _SegmentLabel('System'),
                        ),
                        ButtonSegment(
                          value: Appearance.light,
                          label: _SegmentLabel('Light'),
                        ),
                        ButtonSegment(
                          value: Appearance.dark,
                          label: _SegmentLabel('Dark'),
                        ),
                      ],
                      selected: {settings.appearance},
                      onSelectionChanged: (c) => settings.appearance = c.first,
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: const Text('Style'),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: SegmentedButton<UiStyle>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: UiStyle.folders,
                          label: _SegmentLabel('Folders'),
                        ),
                        ButtonSegment(
                          value: UiStyle.classic,
                          label: _SegmentLabel('Classic'),
                        ),
                      ],
                      selected: {settings.uiStyle},
                      onSelectionChanged: (c) => settings.uiStyle = c.first,
                    ),
                  ),
                ),
              ],
            ),
            _Group(
              title: 'Speech',
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.record_voice_over_outlined),
                  title: const Text('Speak phrases'),
                  subtitle: const Text('Say each recognised sign out loud'),
                  value: settings.autoSpeak,
                  onChanged: (v) => settings.autoSpeak = v,
                ),
                _SliderTile(
                  icon: Icons.speed_rounded,
                  title: 'Speaking rate',
                  value: settings.ttsRate,
                  min: SettingsStore.minRate,
                  max: SettingsStore.maxRate,
                  describe: (v) => v < 0.42
                      ? 'Slow'
                      : v > 0.58
                      ? 'Fast'
                      : 'Normal',
                  onChanged: (v) => settings.ttsRate = v,
                ),
                _SliderTile(
                  icon: Icons.graphic_eq_rounded,
                  title: 'Voice pitch',
                  value: settings.ttsPitch,
                  min: SettingsStore.minPitch,
                  max: SettingsStore.maxPitch,
                  describe: (v) => v < 0.9
                      ? 'Lower'
                      : v > 1.1
                      ? 'Higher'
                      : 'Normal',
                  onChanged: (v) => settings.ttsPitch = v,
                ),
                ListTile(
                  leading: const Icon(Icons.play_circle_outline_rounded),
                  title: const Text('Test the voice'),
                  subtitle: const Text('Says "Hello"'),
                  onTap: () => unawaited(
                    services.tts.speak(
                      'Hello',
                      rate: settings.ttsRate,
                      pitch: settings.ttsPitch,
                    ),
                  ),
                ),
              ],
            ),
            _Group(
              title: 'Recognition',
              children: [
                ListTile(
                  leading: const Icon(Icons.back_hand_outlined),
                  title: const Text('Signing hand'),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: SegmentedButton<DominantHand>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: DominantHand.right,
                          label: _SegmentLabel('Right'),
                        ),
                        ButtonSegment(
                          value: DominantHand.left,
                          label: _SegmentLabel('Left'),
                        ),
                      ],
                      selected: {settings.dominantHand},
                      onSelectionChanged: (c) =>
                          settings.dominantHand = c.first,
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.cameraswitch_outlined),
                  title: const Text('Start with'),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: SegmentedButton<CameraFacing>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: CameraFacing.front,
                          label: _SegmentLabel('Front camera'),
                        ),
                        ButtonSegment(
                          value: CameraFacing.back,
                          label: _SegmentLabel('Back camera'),
                        ),
                      ],
                      selected: {settings.defaultCamera},
                      onSelectionChanged: (c) =>
                          settings.defaultCamera = c.first,
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.tune_rounded),
                  title: const Text('Sensitivity'),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: SegmentedButton<Sensitivity>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: Sensitivity.low,
                          label: _SegmentLabel('Careful'),
                        ),
                        ButtonSegment(
                          value: Sensitivity.normal,
                          label: _SegmentLabel('Normal'),
                        ),
                        ButtonSegment(
                          value: Sensitivity.high,
                          label: _SegmentLabel('Eager'),
                        ),
                      ],
                      selected: {settings.sensitivity},
                      onSelectionChanged: (c) => settings.sensitivity = c.first,
                    ),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.vibration_rounded),
                  title: const Text('Vibrate on each phrase'),
                  value: settings.vibration,
                  onChanged: (v) => settings.vibration = v,
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.scatter_plot_outlined),
                  title: const Text('Show tracking points'),
                  subtitle: const Text('Draw the hand and shoulder points'),
                  value: settings.showOverlay,
                  onChanged: (v) => settings.showOverlay = v,
                ),
                const ListTile(
                  leading: Icon(Icons.sign_language_outlined),
                  title: Text('Sign language'),
                  subtitle: Text('American Sign Language (ASL)'),
                ),
                ListTile(
                  leading: const Icon(Icons.format_list_bulleted_rounded),
                  title: const Text('Vocabulary'),
                  subtitle: Text('${SignCatalogue.length} signs'),
                  trailing: onOpenLibrary == null
                      ? null
                      : const Icon(Icons.chevron_right_rounded),
                  onTap: onOpenLibrary,
                ),
              ],
            ),
            _Group(
              title: 'History',
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.history_rounded),
                  title: const Text('Save phrases to history'),
                  subtitle: const Text('Keep a record on this phone'),
                  value: settings.saveHistory,
                  onChanged: (v) => settings.saveHistory = v,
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
                  subtitle: Text('No account, no uploads'),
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
                const _ModelTile(),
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
            if (showDeveloperTools) const _DeveloperGroup(),
          ],
        ),
      ),
    );
  }
}

/// Training date and test accuracy of the shipped model (plan 14.9), read
/// from `model_info.json` so the number is never typed in by hand.
class _ModelTile extends StatefulWidget {
  const _ModelTile();

  @override
  State<_ModelTile> createState() => _ModelTileState();
}

class _ModelTileState extends State<_ModelTile> {
  Future<String>? _summary;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _summary ??= _describe(DefaultAssetBundle.of(context));
  }

  static Future<String> _describe(AssetBundle bundle) async {
    final json = jsonDecode(
      await bundle.loadString(ModelAssets.info),
    ) as Map<String, Object?>;
    final date = json['trained_at'];
    final accuracy = json['test_mean_sign_accuracy'];
    final percent = accuracy is num ? (accuracy * 100).round() : null;
    return [
      if (percent != null) '$percent% accurate on new signers',
      if (date is String) 'Trained $date',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _summary,
      builder: (context, snapshot) => ListTile(
        leading: const Icon(Icons.model_training_outlined),
        title: const Text('Sign model'),
        subtitle: Text(
          snapshot.hasError
              ? 'Model details could not be read.'
              : snapshot.data ?? 'Loading',
        ),
      ),
    );
  }
}

/// A labelled slider inside a list tile.
class _SliderTile extends StatelessWidget {
  const _SliderTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.describe,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final double value;
  final double min;
  final double max;
  final String Function(double) describe;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text('$title: ${describe(value)}'),
      subtitle: Slider(
        value: value,
        min: min,
        max: max,
        divisions: 6,
        // No value bubble: the title above already shows the value, and the
        // bubble text would be read out a second time by TalkBack. TalkBack
        // reads only the slider node, so name what it sets.
        semanticFormatterCallback: (v) => '$title, ${describe(v)}',
        onChanged: onChanged,
      ),
    );
  }
}

/// Hidden developer entries (plan 11.1); compiled out of normal releases.
class _DeveloperGroup extends StatelessWidget {
  const _DeveloperGroup();

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context).platform;
    return _Group(
      title: 'Developer',
      children: [
        ListTile(
          leading: const Icon(Icons.biotech_outlined),
          title: const Text('Landmark spike'),
          subtitle: Text(
            services.supportsCamera
                ? 'Camera, MediaPipe and TFLite checks'
                : 'Needs the phone; not available in the browser',
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          enabled: services.supportsCamera,
          onTap: () => LandmarkSpikeScreen.open(context, services),
        ),
      ],
    );
  }
}

/// A titled card of list tiles with dividers between them.
/// A segment label that stays on one line and shrinks to fit at large text
/// sizes, instead of breaking a word in the middle ("Syste/m" at 2.0).
class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(text, maxLines: 1, softWrap: false),
    );
  }
}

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
