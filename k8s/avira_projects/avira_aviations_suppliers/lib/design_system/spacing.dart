/// Spacing scale — 4-pt base grid.
abstract final class AppSpacing {
  AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
  static const double giant = 64;
}

/// Border-radius constants.
///
/// More generous radii than typical SaaS tools — echoing the organic design
/// philosophy where soft curves replace mechanical 90-degree angles.
abstract final class AppRadius {
  AppRadius._();

  /// Micro radius — tags, input borders, small chips.
  static const double tag = 10;

  /// Standard card / surface radius.
  static const double card = 16;

  /// Modal / bottom-sheet / drawer radius.
  static const double modal = 24;

  /// Full-pill (capsule) shape.
  static const double pill = 999;
}

/// Icon size constants — maintains visual consistency across icon usage.
abstract final class AppIconSize {
  AppIconSize._();

  static const double xs = 10;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
}

/// Alpha opacity constants for overlay use cases.
abstract final class AppOpacity {
  AppOpacity._();

  static const double overlayLight = 0.15;
  static const double overlayMedium = 0.25;
  static const double overlayStrong = 0.35;
}
