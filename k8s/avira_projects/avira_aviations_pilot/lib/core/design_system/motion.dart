import 'package:flutter/material.dart';

abstract final class AppMotion {
  AppMotion._();

  // ---------------------------------------------------------------------------
  // Durations — hierarchy from responsive micro-interactions to larger motions
  // ---------------------------------------------------------------------------

  /// Fast response — hover states, micro-feedback.
  static const Duration fast = Duration(milliseconds: 120);

  /// Medium transition — list items, card animations.
  static const Duration medium = Duration(milliseconds: 250);

  /// Larger state changes — page transitions, big reveals.
  static const Duration slow = Duration(milliseconds: 350);

  /// Longer orchestrated sequences — hero content, onboarding.
  static const Duration xslow = Duration(milliseconds: 500);

  // ---------------------------------------------------------------------------
  // Curves — prepared for web, desktop, and mobile
  // ---------------------------------------------------------------------------

  /// Primary movement — accelerates out, not in.
  static const Curve easeOut = Curves.easeOutCubic;

  /// Use for elements entering the viewport.
  static const Curve easeIn = Curves.easeInCubic;

  /// Playful spring — use sparingly for memorable moments.
  static const Curve spring = Curves.elasticOut;

  /// Easing to rest — decelerating motion.
  static const Curve decelerate = Curves.decelerate;

  /// Linear — for progress indicators, scrubbing.
  static const Curve linear = Curves.linear;

  // ---------------------------------------------------------------------------
  // Staggered delays — create natural rhythms with variance
  // ---------------------------------------------------------------------------

  /// Base item stagger delay — list items, cards.
  static const Duration itemStagger = Duration(milliseconds: 40);

  /// Section-level stagger — groups of elements.
  static const Duration sectionStagger = Duration(milliseconds: 100);

  /// Returns a staggered delay based on the item index.
  /// Use with flutter_animate's delay() for list animations.
  ///
  /// Example:
  /// ```dart
  /// item.animate()
  ///   .fadeIn(duration: AppMotion.medium, delay: AppMotion.staggerDelay(index))
  /// ```
  static Duration staggerDelay(int index) => itemStagger * index;
}
