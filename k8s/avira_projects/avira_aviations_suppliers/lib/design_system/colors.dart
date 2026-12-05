import 'package:flutter/material.dart';

/// Light-theme color system for Avira Aviation Suppliers.
abstract final class AppColors {
  AppColors._();

  // ---------------------------------------------------------------------------
  // Base surfaces
  // ---------------------------------------------------------------------------
  static const Color base = Color(0xFFF2F5FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFE8EDF6);
  static const Color border = Color(0xFFC8D2E6);
  static const Color borderSubtle = Color(0xFFDAE2F0);

  // ---------------------------------------------------------------------------
  // Text hierarchy
  // ---------------------------------------------------------------------------
  static const Color ink = Color(0xFF0B1826);
  static const Color inkMuted = Color(0xFF3D5470);
  static const Color inkSubtle = Color(0xFF5A7A9B);

  // ---------------------------------------------------------------------------
  // Brand / Accent — Matte Navy
  // ---------------------------------------------------------------------------
  static const Color accent = Color(0xFF1A4480);
  static const Color accentMuted = Color(0xFF0F2D5E);
  static const Color accentSubtle = Color(0xFFE5EDF8);
  static const Color accentGlow = Color(0x331A4480);
  static const Color onAccent = Color(0xFFFFFFFF);

  // ---------------------------------------------------------------------------
  // Status — Pending (Warm Amber)
  // ---------------------------------------------------------------------------
  static const Color statusPending = Color(0xFFC4851F);
  static const Color statusPendingBg = Color(0xFFFEF3E2);

  // ---------------------------------------------------------------------------
  // Status — In Progress (Navy Blue)
  // ---------------------------------------------------------------------------
  static const Color statusInProgress = Color(0xFF1A5FA0);
  static const Color statusInProgressBg = Color(0xFFE6EDF8);

  // ---------------------------------------------------------------------------
  // Status — Completed (Forest Green)
  // ---------------------------------------------------------------------------
  static const Color statusCompleted = Color(0xFF1A6B4A);
  static const Color statusCompletedBg = Color(0xFFE8F4EB);

  // ---------------------------------------------------------------------------
  // Status — Cancelled (Burnt Sienna)
  // ---------------------------------------------------------------------------
  static const Color statusCancelled = Color(0xFFA85448);
  static const Color statusCancelledBg = Color(0xFFF5E8E6);

  // ---------------------------------------------------------------------------
  // Status — Accepted (Navy Blue)
  // ---------------------------------------------------------------------------
  static const Color statusAccepted = Color(0xFF1065A0);
  static const Color statusAcceptedBg = Color(0xFFE1EBF5);

  // ---------------------------------------------------------------------------
  // Status — Info Requested (Amber-Gold)
  // ---------------------------------------------------------------------------
  static const Color statusInfoRequested = Color(0xFF8B5E00);
  static const Color statusInfoRequestedBg = Color(0xFFFFF3CD);

  // ---------------------------------------------------------------------------
  // Status — Warning
  // ---------------------------------------------------------------------------
  static const Color statusWarning = Color(0xFFC4851F);
  static const Color statusWarningBg = Color(0xFFFEF3E2);

  // ---------------------------------------------------------------------------
  // Secondary — Navy-Purple (financial metrics)
  // ---------------------------------------------------------------------------
  static const Color purple = Color(0xFF5A6FA8);
  static const Color purpleBg = Color(0xFFECEEF8);

  // ---------------------------------------------------------------------------
  // Sidebar (dark panel)
  // ---------------------------------------------------------------------------
  static const Color sidebarDark = Color(0xFF0B1826);
  static const Color sidebarMid = Color(0xFF1A3560);
  static const Color onDark = Color(0xFFFFFFFF);

  // ---------------------------------------------------------------------------
  // Auth panel gradient stops
  // ---------------------------------------------------------------------------
  static const Color authPanel0 = Color(0xFF060F1A);
  static const Color authPanel1 = Color(0xFF0B1E38);
  static const Color authPanel2 = Color(0xFF102A4C);
  static const Color authPanel3 = Color(0xFF112B52);
  static const Color authPanel4 = Color(0xFF1A3D6B);

  // Overlay / scrim used by DSDrawer backdrop
  static const Color overlayScrim = Color(0xCC2C2C24);
}
