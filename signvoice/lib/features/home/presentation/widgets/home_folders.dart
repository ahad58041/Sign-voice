import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/sign_tints.dart';
import 'package:signvoice/core/widgets/folder_card.dart';
import 'package:signvoice/features/home/presentation/widgets/sign_of_the_day_folder.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';

/// The three folders on Home: the sign of the day in front, and behind it
/// one folder per category that opens the Signs tab on that category.
class HomeFolders extends StatelessWidget {
  const HomeFolders({
    super.key,
    required this.sign,
    required this.onSign,
    required this.onCategory,
  });

  /// How far each folder behind sticks out above the one in front.
  static const double _step = 22;

  /// Height used by the folders behind the front one.
  static const double behind = _step * 2;

  final SignEntry sign;
  final VoidCallback onSign;
  final ValueChanged<SignCategory> onCategory;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Stack(
          children: [
            Positioned.fill(
              child: FolderCard(
                label: 'Needs',
                semanticLabel: SignCategory.needs.label,
                tint: SignTints.orange,
                tabStart: width - 124 - AppSpacing.xl,
                tabWidth: 124,
                onTap: () => onCategory(SignCategory.needs),
              ),
            ),
            Positioned.fill(
              top: _step,
              child: FolderCard(
                label: SignCategory.greetings.label,
                tint: SignTints.indigo,
                // Between the other two tabs.
                tabStart: math.max(84, (width - 140) / 2 - 14),
                tabWidth: 140,
                onTap: () => onCategory(SignCategory.greetings),
              ),
            ),
            Positioned.fill(
              top: behind,
              child: SignOfTheDayFolder(sign: sign, onTap: onSign),
            ),
          ],
        );
      },
    );
  }
}
