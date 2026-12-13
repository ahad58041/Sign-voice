import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/sign_detail_screen.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_folder_stack.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_row.dart';

/// Signs tab (plan 14.14): every sign as a folder with its drawn hand, the
/// tabs stepping across the screen. Opened from a folder on Home it shows
/// one category, with a button back to all signs.
///
/// The catalogue is bundled and every category has signs (a unit test
/// checks this), so there is no loading, error or empty state.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({
    super.key,
    required this.category,
    required this.onShowAll,
  });

  /// Above this text scale the words no longer fit on the tabs, so the
  /// folders become a plain list.
  static const double _listAboveScale = 1.3;

  static const List<String> _numbers = [
    'No',
    'One',
    'Two',
    'Three',
    'Four',
    'Five',
    'Six',
    'Seven',
    'Eight',
    'Nine',
    'Ten',
  ];

  /// The category to show; null means all signs.
  final SignCategory? category;

  /// Called by the "All signs" button.
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final filter = category;
    final signs = filter == null
        ? [
            for (final group in SignCategory.values)
              ...SignCatalogue.inCategory(group),
          ]
        : SignCatalogue.inCategory(filter);
    final count = signs.length < _numbers.length
        ? _numbers[signs.length]
        : '${signs.length}';
    void open(SignEntry sign) => SignDetailScreen.open(context, sign);
    final largeText =
        MediaQuery.textScalerOf(context).scale(16) / 16 > _listAboveScale;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: AppSpacing.screen,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            filter == null ? '$count signs' : filter.label,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        actions: [
          if (filter != null)
            TextButton(onPressed: onShowAll, child: const Text('All signs')),
          const SizedBox(width: AppSpacing.md),
        ],
      ),
      body: largeText
          ? ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                0,
                AppSpacing.screen,
                AppSpacing.xl,
              ),
              itemCount: signs.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (_, i) =>
                  SignRow(sign: signs[i], onTap: () => open(signs[i])),
            )
          : SignFolderStack(signs: signs, onSign: open),
    );
  }
}
