import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/sign_tints.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_hand.dart';

/// One sign as a full-width button, used instead of a folder at large text.
class SignRow extends StatelessWidget {
  const SignRow({super.key, required this.sign, required this.onTap});

  final SignEntry sign;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = SignTints.forSign(sign.id);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: tint.container,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 92),
              child: Row(
                children: [
                  SizedBox(
                    width: 92,
                    height: 92,
                    child: ClipRect(child: SignHand(signId: sign.id)),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      sign.displayText,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(color: tint.onContainer),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
