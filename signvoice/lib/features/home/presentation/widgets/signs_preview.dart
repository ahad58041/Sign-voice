import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';

/// Every supported sign as a chip. Tapping one opens its detail page.
class SignsPreview extends StatelessWidget {
  const SignsPreview({super.key, required this.onSignTap});

  final ValueChanged<SignEntry> onSignTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final sign in SignCatalogue.all)
          ActionChip(
            label: Text(sign.displayText),
            onPressed: () => onSignTap(sign),
          ),
      ],
    );
  }
}
