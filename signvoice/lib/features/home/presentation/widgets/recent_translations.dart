import 'dart:async';

import 'package:flutter/material.dart';

import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/widgets/empty_state.dart';
import 'package:signvoice/features/history/domain/history_repository.dart';
import 'package:signvoice/features/history/domain/translation_record.dart';
import 'package:signvoice/features/history/presentation/widgets/translation_tile.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';

/// The newest saved phrases on the dashboard (plan 14.10), read from the
/// history repository so nothing is cached twice.
class RecentTranslations extends StatefulWidget {
  const RecentTranslations({super.key});

  /// How many phrases the dashboard shows.
  static const int count = 3;

  @override
  State<RecentTranslations> createState() => _RecentTranslationsState();
}

class _RecentTranslationsState extends State<RecentTranslations> {
  HistoryRepository? _history;
  Future<List<TranslationRecord>>? _records;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final history = AppScope.of(context).history;
    if (history == _history) return;
    _history?.removeListener(_reload);
    _history = history..addListener(_reload);
    _records = history.recent(limit: RecentTranslations.count);
  }

  @override
  void dispose() {
    _history?.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    if (!mounted) return;
    final records = _history?.recent(limit: RecentTranslations.count);
    setState(() {
      _records = records;
    });
  }

  void _speak(TranslationRecord record) {
    final services = AppScope.of(context);
    unawaited(
      services.tts.speak(
        SignCatalogue.byId(record.signId)?.spokenText ?? record.phrase,
        rate: services.settings.ttsRate,
        pitch: services.settings.ttsPitch,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<TranslationRecord>>(
      future: _records,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Card(
            child: EmptyState(
              compact: true,
              icon: Icons.error_outline_rounded,
              title: 'History could not be opened',
              message: 'Open the History tab to try again.',
            ),
          );
        }
        final records = snapshot.data;
        if (records == null) {
          return const SizedBox(
            height: 96,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (records.isEmpty) {
          return const Card(
            child: EmptyState(
              compact: true,
              icon: Icons.history_rounded,
              title: 'No translations yet',
              message:
                  'Phrases SignVoice recognises will show up here, newest '
                  'first.',
            ),
          );
        }
        return Column(
          children: [
            for (final record in records)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: TranslationTile(
                  record: record,
                  relative: true,
                  onSpeak: () => _speak(record),
                ),
              ),
          ],
        );
      },
    );
  }
}
