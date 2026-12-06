import 'dart:async';

import 'package:flutter/material.dart';

import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/widgets/empty_state.dart';
import 'package:signvoice/features/history/domain/day_label.dart';
import 'package:signvoice/features/history/domain/history_repository.dart';
import 'package:signvoice/features/history/domain/translation_record.dart';
import 'package:signvoice/features/history/presentation/widgets/translation_tile.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';

/// History tab (plan 14.8): saved phrases, newest first and grouped by day.
/// Tap to hear a phrase again, swipe to delete with undo, clear all.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  Future<List<TranslationRecord>>? _records;
  HistoryRepository? _history;

  /// Rows deleted on screen whose database delete may still be running. A
  /// swiped row must leave the list in the same frame (Dismissible).
  final Set<int> _hidden = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final history = AppScope.of(context).history;
    if (history == _history) return;
    _history?.removeListener(_reload);
    _history = history..addListener(_reload);
    _records = history.recent();
  }

  @override
  void dispose() {
    _history?.removeListener(_reload);
    super.dispose();
  }

  /// Reloads after a new phrase, a delete, an undo or a retry.
  void _reload() {
    if (!mounted) return;
    final records = _history?.recent();
    setState(() {
      _records = records;
    });
  }

  void _speak(TranslationRecord record) {
    final services = AppScope.of(context);
    final spoken = SignCatalogue.byId(record.signId)?.spokenText;
    unawaited(
      services.tts.speak(
        spoken ?? record.phrase,
        rate: services.settings.ttsRate,
        pitch: services.settings.ttsPitch,
      ),
    );
  }

  Future<void> _delete(TranslationRecord record) async {
    final history = AppScope.of(context).history;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _hidden.add(record.id);
    });
    await history.delete(record.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "${record.phrase}"'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              _hidden.remove(record.id);
              unawaited(history.restore(record));
            },
          ),
        ),
      );
  }

  Future<void> _clearAll() async {
    final history = AppScope.of(context).history;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear all history?'),
        content: const Text(
          'Every saved phrase is deleted from this phone. This cannot be '
          'undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
    if (confirmed == true) await history.clear();
  }

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);

    return ListenableBuilder(
      listenable: services.settings,
      builder: (context, _) {
        return FutureBuilder<List<TranslationRecord>>(
          future: _records,
          builder: (context, snapshot) {
            final records = snapshot.data;
            return Scaffold(
              appBar: AppBar(
                title: const Text('History'),
                actions: [
                  if (records != null && records.isNotEmpty)
                    IconButton(
                      tooltip: 'Clear all history',
                      icon: const Icon(Icons.delete_sweep_outlined),
                      onPressed: () => unawaited(_clearAll()),
                    ),
                  const SizedBox(width: AppSpacing.xs),
                ],
              ),
              body: _body(snapshot, services.settings.saveHistory),
            );
          },
        );
      },
    );
  }

  Widget _body(AsyncSnapshot<List<TranslationRecord>> snapshot, bool saving) {
    if (snapshot.hasError) {
      return _Centred(
        child: EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'History could not be opened',
          message:
              'Live translation still works, but phrases cannot be shown or '
              'saved right now.\n\nDetails: ${snapshot.error}',
          action: OutlinedButton(
            onPressed: _reload,
            child: const Text('Try again'),
          ),
        ),
      );
    }
    final records = snapshot.data
        ?.where((r) => !_hidden.contains(r.id))
        .toList();
    if (records == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (records.isEmpty) {
      return _Centred(
        child: saving
            ? const EmptyState(
                icon: Icons.history_rounded,
                title: 'No translations yet',
                message:
                    'Each phrase SignVoice recognises is saved here on this '
                    'phone, newest first, so you can play it again. Nothing '
                    'is uploaded.',
              )
            : EmptyState(
                icon: Icons.history_toggle_off_rounded,
                title: 'History is off',
                message:
                    'Recognised phrases are not being saved. Turn history on '
                    'to keep a record on this phone.',
                action: OutlinedButton(
                  onPressed: () =>
                      AppScope.of(context).settings.saveHistory = true,
                  child: const Text('Turn history on'),
                ),
              ),
      );
    }

    final now = DateTime.now();
    final rows = <Widget>[
      if (!saving)
        const Padding(
          padding: EdgeInsets.only(bottom: AppSpacing.md),
          child: Text('History is off: new phrases are not saved.'),
        ),
    ];
    String? day;
    for (final record in records) {
      final label = dayLabel(record.createdAt, now);
      if (label != day) {
        day = label;
        rows.add(
          Padding(
            padding: EdgeInsets.only(
              top: rows.isEmpty ? 0 : AppSpacing.xl,
              bottom: AppSpacing.sm,
              left: AppSpacing.xs,
            ),
            child: Semantics(
              header: true,
              child: Text(label, style: Theme.of(context).textTheme.titleSmall),
            ),
          ),
        );
      }
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Dismissible(
            key: ValueKey(record.id),
            direction: DismissDirection.endToStart,
            background: const _DeleteBackground(),
            onDismissed: (_) => unawaited(_delete(record)),
            child: TranslationTile(
              record: record,
              onSpeak: () => _speak(record),
              onDelete: () => unawaited(_delete(record)),
            ),
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.md,
        AppSpacing.screen,
        AppSpacing.xxxl,
      ),
      children: rows,
    );
  }
}

class _Centred extends StatelessWidget {
  const _Centred({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(child: SingleChildScrollView(child: child)),
    );
  }
}

/// Shown behind a row while it is swiped away.
class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.only(right: AppSpacing.xl),
          child: Icon(
            Icons.delete_outline_rounded,
            color: colors.onErrorContainer,
          ),
        ),
      ),
    );
  }
}
