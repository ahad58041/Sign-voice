import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/sign_tints.dart';
import 'package:signvoice/features/history/domain/day_label.dart';
import 'package:signvoice/features/history/domain/translation_record.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_demo_thumbnail.dart';

/// One saved phrase: a still of the signer, phrase, category and time, with buttons to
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
    final tint = SignTints.forSign(record.signId, Theme.of(context).brightness);

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: sign == null
            ? _UnknownSign(tint: tint)
            : SignDemoThumbnail(sign: sign, size: 40, radius: AppRadius.sm),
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

/// A sign the catalogue no longer has (an older model): the sign-language
/// icon on the id's tint, the same size as a monogram.
class _UnknownSign extends StatelessWidget {
  const _UnknownSign({required this.tint});

  final SignTint tint;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 40,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tint.container,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Icon(
          Icons.sign_language_outlined,
          size: 22,
          color: tint.onContainer,
        ),
      ),
    );
  }
}
