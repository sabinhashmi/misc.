import 'package:flutter/material.dart';

/// Responsive breakpoints for adaptive layouts
/// Mobile-first approach: design for mobile, then adapt for larger screens
class Breakpoints {
  /// Mobile devices (phones in portrait)
  static const double mobile = 600;

  /// Tablet devices (tablets in portrait, phones in landscape)
  static const double tablet = 900;

  /// Desktop devices (tablets in landscape, desktop screens)
  static const double desktop = 1200;

  /// Large desktop devices (large desktop screens)
  static const double largeDesktop = 1600;
}

/// Extension to check device type based on screen width
extension ResponsiveContext on BuildContext {
  /// Check if current screen is mobile size
  bool get isMobile => MediaQuery.of(this).size.width < Breakpoints.mobile;

  /// Check if current screen is tablet size
  bool get isTablet =>
      MediaQuery.of(this).size.width >= Breakpoints.mobile &&
      MediaQuery.of(this).size.width < Breakpoints.desktop;

  /// Check if current screen is desktop size
  bool get isDesktop => MediaQuery.of(this).size.width >= Breakpoints.desktop;

  /// Check if screen is small (mobile or small tablet)
  bool get isSmallScreen => MediaQuery.of(this).size.width < Breakpoints.tablet;

  /// Get screen width
  double get screenWidth => MediaQuery.of(this).size.width;

  /// Get screen height
  double get screenHeight => MediaQuery.of(this).size.height;

  /// Get safe horizontal padding based on screen width
  double get responsiveHorizontalPadding {
    if (isMobile) return 16.0;
    if (isTablet) return 32.0;
    return 48.0;
  }
}

/// Responsive value selector based on screen size
class Responsive {
  /// Returns different values based on screen breakpoints
  static T valueWhen<T>({
    required BuildContext context,
    required T mobile,
    T? tablet,
    T? desktop,
  }) {
    final width = MediaQuery.of(context).size.width;

    if (width >= Breakpoints.desktop) {
      return desktop ?? tablet ?? mobile;
    } else if (width >= Breakpoints.mobile) {
      return tablet ?? mobile;
    } else {
      return mobile;
    }
  }

  /// Returns a widget from a builder function based on screen size
  static Widget builder({
    required Widget Function(BuildContext context, BoxConstraints constraints)
    builder,
  }) {
    return LayoutBuilder(builder: builder);
  }
}
