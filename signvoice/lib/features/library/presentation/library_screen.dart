import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/widgets/empty_state.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/sign_detail_screen.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_list_tile.dart';

/// Library tab: every supported sign, filterable by category.
///
/// The catalogue is bundled, so there is no loading or error state; the
/// empty state covers a filter that matches nothing.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  /// Selected filter; null means all signs.
  SignCategory? _category;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final category = _category;
    final signs = category == null
        ? SignCatalogue.all
        : SignCatalogue.inCategory(category);

    return Scaffold(
      appBar: AppBar(title: const Text('Sign library')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.xl,
          AppSpacing.screen,
          AppSpacing.xxxl,
        ),
        children: [
          Text(
            'The ${SignCatalogue.length} everyday ASL signs SignVoice is '
            'learning to recognise. Tap a sign to see how to perform it.',
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _FilterChip(
                label: 'All',
                count: SignCatalogue.length,
                selected: category == null,
                onSelected: () => setState(() => _category = null),
              ),
              for (final option in SignCategory.values)
                _FilterChip(
                  label: option.label,
                  count: SignCatalogue.inCategory(option).length,
                  selected: category == option,
                  onSelected: () => setState(() => _category = option),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            clipBehavior: Clip.antiAlias,
            child: signs.isEmpty
                ? const EmptyState(
                    compact: true,
                    icon: Icons.search_off_rounded,
                    title: 'No signs in this group',
                    message: 'Choose another group to see more signs.',
                  )
                : Column(
                    children: [
                      for (var i = 0; i < signs.length; i++) ...[
                        if (i > 0) const Divider(indent: 76),
                        SignListTile(
                          sign: signs[i],
                          onTap: () => SignDetailScreen.open(context, signs[i]),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Category chip with the number of signs it holds.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text('$label  $count'),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onSelected(),
    );
  }
}
