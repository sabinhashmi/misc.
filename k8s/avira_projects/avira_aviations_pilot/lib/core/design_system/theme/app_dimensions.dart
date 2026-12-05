/// Standardized dimensions for consistent UI elements.
/// Optimized for modern mobile touch targets and visual balance.
class AppDimensions {
  // Border Radius - Modern, slightly softer corners
  static const double radiusXs = 4.0;
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusCard = 16.0;
  static const double radiusXl = 24.0;
  static const double radiusXxl = 32.0;
  static const double radiusCircular = 999.0;

  // Elevation (Shadow depth) - Subtle and diffused
  static const double elevationNone = 0.0;
  static const double elevationXs = 1.0; // Cards
  static const double elevationSm = 2.0; // Hover/Active
  static const double elevationMd = 6.0; // Dialogs
  static const double elevationLg = 12.0; // Modals

  // Icon Sizes
  static const double iconXs = 16.0;
  static const double iconSm = 20.0;
  static const double iconMd = 24.0; // Standard interactive icon
  static const double iconLg = 32.0;
  static const double iconXl = 48.0;

  // Interactive Elements Constraints
  static const double buttonHeightSm = 36.0;
  static const double buttonHeightMd = 48.0; // Standard primary button
  static const double buttonHeightLg = 56.0; // Large/Full width actions

  static const double inputHeight = 48.0;

  // Backward Compatibility

  static const double inputHeightMd = 52.0; // Standard input
  static const double inputHeightLg = 60.0;

  // Layout Constraints
  static const double cardMaxWidth = 600.0;
  static const double maxContentWidth = 1200.0;

  // Specific Component Dimensions
  static const double appBarHeight = 60.0;
  static const double bottomNavBarHeight = 72.0;
  static const double fabSize = 56.0;

  // Border Widths
  static const double borderThin = 1.0;
  static const double borderMedium = 1.5;
  static const double borderThick = 2.0;
}
