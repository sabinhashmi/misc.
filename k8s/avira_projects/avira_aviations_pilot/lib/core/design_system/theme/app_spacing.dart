import 'package:flutter/material.dart';

/// Spacing scale — 4-pt base grid.
abstract final class AppSpacing {
  AppSpacing._();

  static const double xxxs = 2;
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

// ---------------------------------------------------------------------------
// Convenience EdgeInsets constants
// ---------------------------------------------------------------------------

/// Zero padding
const EdgeInsets p0 = EdgeInsets.zero;

/// Standard all-around padding
const EdgeInsets pXs = EdgeInsets.all(AppSpacing.xs);
const EdgeInsets pSm = EdgeInsets.all(AppSpacing.sm);
const EdgeInsets pMd = EdgeInsets.all(AppSpacing.md);
const EdgeInsets pLg = EdgeInsets.all(AppSpacing.lg);
const EdgeInsets pXl = EdgeInsets.all(AppSpacing.xl);

/// Horizontal padding
const EdgeInsets phXs = EdgeInsets.symmetric(horizontal: AppSpacing.xs);
const EdgeInsets phSm = EdgeInsets.symmetric(horizontal: AppSpacing.sm);
const EdgeInsets phMd = EdgeInsets.symmetric(horizontal: AppSpacing.md);
const EdgeInsets phLg = EdgeInsets.symmetric(horizontal: AppSpacing.lg);
const EdgeInsets phXl = EdgeInsets.symmetric(horizontal: AppSpacing.xl);

/// Vertical padding
const EdgeInsets pvXs = EdgeInsets.symmetric(vertical: AppSpacing.xs);
const EdgeInsets pvSm = EdgeInsets.symmetric(vertical: AppSpacing.sm);
const EdgeInsets pvMd = EdgeInsets.symmetric(vertical: AppSpacing.md);
const EdgeInsets pvLg = EdgeInsets.symmetric(vertical: AppSpacing.lg);
const EdgeInsets pvXl = EdgeInsets.symmetric(vertical: AppSpacing.xl);

/// Left padding
const EdgeInsets plXs = EdgeInsets.only(left: AppSpacing.xs);
const EdgeInsets plSm = EdgeInsets.only(left: AppSpacing.sm);
const EdgeInsets plMd = EdgeInsets.only(left: AppSpacing.md);
const EdgeInsets plLg = EdgeInsets.only(left: AppSpacing.lg);
const EdgeInsets plXl = EdgeInsets.only(left: AppSpacing.xl);

/// Right padding
const EdgeInsets prXs = EdgeInsets.only(right: AppSpacing.xs);
const EdgeInsets prSm = EdgeInsets.only(right: AppSpacing.sm);
const EdgeInsets prMd = EdgeInsets.only(right: AppSpacing.md);
const EdgeInsets prLg = EdgeInsets.only(right: AppSpacing.lg);
const EdgeInsets prXl = EdgeInsets.only(right: AppSpacing.xl);

/// Top padding
const EdgeInsets ptXs = EdgeInsets.only(top: AppSpacing.xs);
const EdgeInsets ptSm = EdgeInsets.only(top: AppSpacing.sm);
const EdgeInsets ptMd = EdgeInsets.only(top: AppSpacing.md);
const EdgeInsets ptLg = EdgeInsets.only(top: AppSpacing.lg);
const EdgeInsets ptXl = EdgeInsets.only(top: AppSpacing.xl);

/// Bottom padding
const EdgeInsets pbXs = EdgeInsets.only(bottom: AppSpacing.xs);
const EdgeInsets pbSm = EdgeInsets.only(bottom: AppSpacing.sm);
const EdgeInsets pbMd = EdgeInsets.only(bottom: AppSpacing.md);
const EdgeInsets pbLg = EdgeInsets.only(bottom: AppSpacing.lg);
const EdgeInsets pbXl = EdgeInsets.only(bottom: AppSpacing.xl);

/// Section padding helpers
const EdgeInsets sectionStart = EdgeInsets.only(top: AppSpacing.xl);
const EdgeInsets sectionEnd = EdgeInsets.only(bottom: AppSpacing.xxl);
