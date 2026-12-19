import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/hand_colors.dart';
import 'package:signvoice/core/theme/sign_tints.dart';
import 'package:signvoice/core/widgets/folder_card.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/library/presentation/widgets/sign_hand.dart';

/// The signs as overlapping folders, like a file drawer. The tabs step
/// left, middle, right; each hand stands in the third that neither its own
/// tab nor the next folder's tab uses.
///
/// The folders share the height there is, and scroll on short phones.
class SignFolderStack extends StatelessWidget {
  const SignFolderStack({super.key, required this.signs, required this.onSign});

  static const int _columns = 3;
  static const double _minStep = 76;
  static const double _maxStep = 124;
  static const double _tabWidth = 132;

  final List<SignEntry> signs;
  final ValueChanged<SignEntry> onSign;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final step =
            ((constraints.maxHeight - FolderCard.tabHeight) / signs.length)
                .clamp(_minStep, _maxStep);
        final width = constraints.maxWidth - AppSpacing.screen * 2;
        final column = width / _columns;

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
          child: SizedBox(
            // The last folder runs under the navigation bar's edge.
            height: step * signs.length + FolderCard.tabHeight,
            child: Stack(
              children: [
                for (final (i, sign) in signs.indexed)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: step * i,
                    // Each folder reaches behind the next one.
                    height: i == signs.length - 1
                        ? step + FolderCard.tabHeight
                        : step + FolderCard.tabHeight * 2,
                    child: FolderCard(
                      label: sign.displayText,
                      semanticLabel: '${sign.displayText}, ${sign.handsLabel}',
                      tint: SignTints.forSign(sign.id),
                      tabStart:
                          4 + (i % _columns) * (width - _tabWidth - 8) / 2,
                      tabWidth: _tabWidth,
                      onTap: () => onSign(sign),
                      child: Stack(
                        children: [
                          Positioned(
                            left: column * ((i + 2) % _columns),
                            top: 0,
                            width: column,
                            // A little taller than what shows, so the
                            // sleeve goes down behind the next folder.
                            height: step * 1.2,
                            child: SignHand(
                              signId: sign.id,
                              colors:
                                  HandIllustrationColors.tones[i %
                                      HandIllustrationColors.tones.length],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
