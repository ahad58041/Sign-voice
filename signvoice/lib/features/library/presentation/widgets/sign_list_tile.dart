import 'package:flutter/material.dart';

import 'package:signvoice/core/widgets/sign_monogram.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';

/// One row in the library list: monogram, sign name, category and hands.
class SignListTile extends StatelessWidget {
  const SignListTile({super.key, required this.sign, required this.onTap});

  final SignEntry sign;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: SignMonogram(text: sign.monogram, size: 44),
      title: Text(sign.displayText),
      subtitle: Text(
        '${sign.category.label}, ${sign.handsLabel.toLowerCase()}',
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}
