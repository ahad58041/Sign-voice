import 'package:flutter/material.dart';

import 'package:signvoice/core/widgets/sign_monogram.dart';
import 'package:signvoice/features/history/domain/day_label.dart';
import 'package:signvoice/features/history/domain/translation_record.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';

/// One saved phrase: monogram, phrase, category and time, with buttons to
/// hear it again and (optionally) delete it.
class TranslationTile extends StatelessWidget {
  const TranslationTile({
    super.key,
    required this.record,
    required this.onSpeak,
    this.onDelete,
    this.relative = false,
  });

  final TranslationRecord record;
  final VoidCallback onSpeak;
  final VoidCallback? onDelete;

  /// "5 min ago" instead of the clock time (dashboard).
  final bool relative;

  @override
  Widget build(BuildContext context) {
    final sign = SignCatalogue.byId(record.signId);
    final time = relative
        ? relativeTime(record.createdAt, DateTime.now())
        : clockTime(record.createdAt);
    final category = sign?.category.label;
    final delete = onDelete;

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: sign == null
            ? const Icon(Icons.sign_language_outlined)
            : SignMonogram(text: sign.monogram, size: 40),
        title: Text(record.phrase),
        subtitle: Text(category == null ? time : '$category, $time'),
        onTap: onSpeak,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Say "${record.phrase}" again',
              icon: const Icon(Icons.volume_up_outlined),
              onPressed: onSpeak,
            ),
            if (delete != null)
              IconButton(
                tooltip: 'Delete "${record.phrase}"',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: delete,
              ),
          ],
        ),
      ),
    );
  }
}
