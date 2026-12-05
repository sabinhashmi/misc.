import 'package:flutter/material.dart';

/// Elevation shadow presets with organic, earth-toned tints.
///
/// Shadows are tinted with moss green and deep loam instead of pure black,
/// giving surfaces a warm, grounded feel — as if lit by natural light.
abstract final class AppShadows {
  AppShadows._();

  // ---------------------------------------------------------------------------
  // Card — subtle warm lift for surface-level cards
  // ---------------------------------------------------------------------------
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x0A1A4480), // matte navy 4%
      blurRadius: 6,
      spreadRadius: 0,
      offset: Offset(0, 2),
    ),
    BoxShadow(
      color: Color(0x060B1826), // deep navy 2%
      blurRadius: 16,
      spreadRadius: -2,
      offset: Offset(0, 5),
    ),
  ];

  // ---------------------------------------------------------------------------
  // Elevated — stronger shadow for hovered cards / popovers
  // ---------------------------------------------------------------------------
  static const List<BoxShadow> elevated = [
    BoxShadow(
      color: Color(0x181A4480), // matte navy 9%
      blurRadius: 28,
      spreadRadius: 0,
      offset: Offset(0, 10),
    ),
    BoxShadow(
      color: Color(0x080B1826), // deep navy 3%
      blurRadius: 8,
      spreadRadius: -2,
      offset: Offset(0, 2),
    ),
  ];

  // ---------------------------------------------------------------------------
  // Modal — shadow for drawers / modals layered above content
  // ---------------------------------------------------------------------------
  static const List<BoxShadow> modal = [
    BoxShadow(
      color: Color(0x220B1826), // deep navy 13%
      blurRadius: 48,
      spreadRadius: 0,
      offset: Offset(-6, 0),
    ),
  ];
}
