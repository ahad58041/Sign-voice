/// Spacing tokens on a 4 dp grid.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  /// Horizontal padding of every screen.
  static const double screen = 20;

  /// Gap between tiles in a bento row.
  static const double tileGap = 12;

  /// Vertical gap between sections (plan 14.13: 32, on the 8 dp rhythm).
  static const double section = 32;
}

/// Corner radius tokens. Larger surfaces get larger radii, and an inner
/// panel's radius is its parent's minus the padding between them.
abstract final class AppRadius {
  /// Small tiles and icon containers.
  static const double sm = 10;

  /// Buttons and inputs.
  static const double md = 14;

  /// List cards and grouped lists.
  static const double lg = 18;

  /// Panels inside a tile, such as the hand panel in the hero.
  static const double tile = 20;

  /// Bento tiles and cards.
  static const double xl = 24;

  /// The hero tile on Home and the top corners of the camera sheets.
  static const double header = 28;

  /// Chips and status pills.
  static const double pill = 999;
}
