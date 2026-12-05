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

  /// Vertical gap between dashboard sections.
  static const double section = 28;
}

/// Corner radius tokens. Larger surfaces get larger radii.
abstract final class AppRadius {
  /// Small tiles and icon containers.
  static const double sm = 10;

  /// Buttons and inputs.
  static const double md = 14;

  /// Cards and grouped lists.
  static const double lg = 18;

  /// Panels on the home header.
  static const double xl = 24;

  /// Bottom corners of the home header.
  static const double header = 28;

  /// Chips and status pills.
  static const double pill = 999;
}
