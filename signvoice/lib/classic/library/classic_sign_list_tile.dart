import 'package:flutter/material.dart';

import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_demo_thumbnail.dart';

/// One row in the library list: a still drawing of the sign, its name,
/// category and hands.
class ClassicSignListTile extends StatelessWidget {
  const ClassicSignListTile({
    super.key,
    required this.sign,
    required this.onTap,
  });

  final SignEntry sign;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: SignDemoThumbnail(sign: sign),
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
