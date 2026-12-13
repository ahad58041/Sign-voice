import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/sign_tints.dart';

/// A file folder: a rounded card with a labelled tab on its top edge
/// (plan 14.14). The whole folder is one button, not only the tab.
///
/// Folders are stacked with their tabs at different [tabStart]s, so the
/// tabs step across the screen.
class FolderCard extends StatelessWidget {
  const FolderCard({
    super.key,
    required this.label,
    required this.tint,
    required this.tabStart,
    required this.tabWidth,
    required this.onTap,
    this.semanticLabel,
    this.child,
  });

  /// Height of the tab above the body.
  static const double tabHeight = 38;

  final String label;
  final SignTint tint;

  /// Distance of the tab from the folder's left edge.
  final double tabStart;
  final double tabWidth;
  final VoidCallback onTap;

  /// What a screen reader says for the folder; [label] if null.
  final String? semanticLabel;

  /// Content below the tab.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge
        ?.copyWith(color: tint.onContainer);

    return Semantics(
      container: true,
      button: true,
      label: semanticLabel ?? label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: tint.container,
        elevation: 2,
        shadowColor: Colors.black38,
        shape: FolderBorder(tabStart: tabStart, tabWidth: tabWidth),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: tabHeight,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.only(left: tabStart),
                    child: SizedBox(
                      width: tabWidth,
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        softWrap: false,
                        style: style,
                      ),
                    ),
                  ),
                ),
              ),
              if (child != null) Expanded(child: child!),
            ],
          ),
        ),
      ),
    );
  }
}

/// The folder outline: a tab with sloped, rounded shoulders on a card.
class FolderBorder extends ShapeBorder {
  /// Creates the outline with a tab [tabWidth] wide from [tabStart].
  const FolderBorder({
    required this.tabStart,
    required this.tabWidth,
    this.tabHeight = FolderCard.tabHeight,
    this.radius = AppRadius.tile,
  });

  final double tabStart;
  final double tabWidth;
  final double tabHeight;
  final double radius;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final r = radius, h = tabHeight, x = tabStart, end = tabStart + tabWidth;
    final w = rect.width;
    return (Path()
          ..moveTo(0, h + r)
          ..quadraticBezierTo(0, h, r, h)
          ..lineTo(x, h)
          ..cubicTo(x + 12, h, x + 10, 0, x + 28, 0)
          ..lineTo(end - 28, 0)
          ..cubicTo(end - 10, 0, end - 12, h, end, h)
          ..lineTo(w - r, h)
          ..quadraticBezierTo(w, h, w, h + r)
          ..lineTo(w, rect.height - r)
          ..quadraticBezierTo(w, rect.height, w - r, rect.height)
          ..lineTo(r, rect.height)
          ..quadraticBezierTo(0, rect.height, 0, rect.height - r)
          ..close())
        .shift(rect.topLeft);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => FolderBorder(
    tabStart: tabStart * t,
    tabWidth: tabWidth * t,
    tabHeight: tabHeight * t,
    radius: radius * t,
  );
}
