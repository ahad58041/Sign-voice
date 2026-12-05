import 'package:flutter/material.dart';

import 'package:signvoice/core/constants/app_assets.dart';

/// The launcher icon artwork in a rounded square, used next to the app name.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();

    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: Image.asset(
        AppAssets.brandMark,
        width: size,
        height: size,
        cacheWidth: pixels,
        cacheHeight: pixels,
        semanticLabel: 'SignVoice logo',
      ),
    );
  }
}
