import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ── Surfaces ──────────────────────────────────────────────────
  static const Color canvas = Color(0xFFF4F7FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceElevated = Color(0xFFECF0F7);
  static const Color surfaceLow = Color(0xFFE4E9F2);
  static const Color border = Color(0xFFCDD5E4);
  static const Color borderSubtle = Color(0xFFDDE4EF);

  // ── Primary brand — rich navy ─────────────────────────────────
  static const Color primary = Color(0xFF0D2151);
  static const Color primaryDark = Color(0xFF071535);
  static const Color primaryTint = Color(0xFFEBF0FB);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // ── Accent — sky blue CTAs & links ───────────────────────────
  static const Color accent = Color(0xFF1565C0);
  static const Color accentTint = Color(0xFFE3EEFF);
  static const Color onAccent = Color(0xFFFFFFFF);

  // ── Ink (typography) ─────────────────────────────────────────
  static const Color ink = Color(0xFF0B1726);
  static const Color inkSecondary = Color(0xFF334E68);
  static const Color inkMuted = Color(0xFF627D98);
  static const Color inkSubtle = Color(0xFF9FB3C8);

  // ── Status — full 6-colour taxonomy ──────────────────────────
  static const Color statusPending = Color(0xFFC47F17);
  static const Color statusPendingBg = Color(0xFFFEF3E2);
  static const Color statusAccepted = Color(0xFF1565C0);
  static const Color statusAcceptedBg = Color(0xFFE3EEFF);
  static const Color statusInProgress = Color(0xFF1A5FA0);
  static const Color statusInProgressBg = Color(0xFFE6EDF8);
  static const Color statusCompleted = Color(0xFF1B6E4B);
  static const Color statusCompletedBg = Color(0xFFE8F4EB);
  static const Color statusRejected = Color(0xFFB83C32);
  static const Color statusRejectedBg = Color(0xFFF5E8E6);
  static const Color statusCancelled = Color(0xFF8B6914);
  static const Color statusCancelledBg = Color(0xFFFFF3CD);
  static const Color statusInfoReq = Color(0xFF8B5E00);
  static const Color statusInfoReqBg = Color(0xFFFFF3CD);

  // ── Feedback ─────────────────────────────────────────────────
  static const Color success = Color(0xFF1B6E4B);
  static const Color successTint = Color(0xFFE8F4EB);
  static const Color warning = Color(0xFFC47F17);
  static const Color warningTint = Color(0xFFFEF3E2);
  static const Color error = Color(0xFFB83C32);
  static const Color errorDark = Color(0xFF8B2A21);
  static const Color errorTint = Color(0xFFFFEDEB);
  static const Color info = Color(0xFF1565C0);
  static const Color infoTint = Color(0xFFE3EEFF);

  // ── Gradients ─────────────────────────────────────────────────
  static const Color gradientStart = Color(0xFF0A1A3A);
  static const Color gradientEnd = Color(0xFF1A3D7A);

  // ── Coral / CTA accent ────────────────────────────────────────
  static const Color coral = Color(0xFFE8533A);
  static const Color coralTint = Color(0xFFFFF0ED);
  static const Color onCoral = Color(0xFFFFFFFF);

  // ── Utility ──────────────────────────────────────────────────
  static const Color transparent = Colors.transparent;
  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);
  static const Color overlay = Color(0x660D2151);

  // ── Compatibility aliases ─────────────────────────────────────
  static const Color surfaceDim = surfaceElevated;
  static const Color borderStrong = border;
  static const Color brand = primary;
  static const Color brandDark = primaryDark;
  static const Color brandDeep = Color(0xFF030D1E);
  static const Color brandTint = primaryTint;
  static const Color brandSubtle = Color(0xFFB8C9DE);
  static const Color accentLight = accentTint;
  static const Color danger = error;
  static const Color dangerLight = errorTint;
  static const Color warningLight = warningTint;
  static const Color brandGradientStart = gradientStart;
  static const Color brandGradientEnd = gradientEnd;
}
