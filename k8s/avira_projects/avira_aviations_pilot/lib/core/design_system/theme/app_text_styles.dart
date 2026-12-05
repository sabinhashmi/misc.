import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Typography scale for Avira Aviation.
abstract final class AppTextStyles {
  AppTextStyles._();

  // ── Scale ────────────────────────────────────────────────────

  static TextStyle get displayXl => GoogleFonts.sora(
    fontSize: 36,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.1,
  );

  /// Numeric variant for KPI display with tabular figures
  static TextStyle get displayXlNumeric => GoogleFonts.sora(
    fontSize: 36,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.1,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static TextStyle get display => GoogleFonts.sora(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.2,
  );

  /// Numeric variant for KPI display with tabular figures
  static TextStyle get displayNumeric => GoogleFonts.sora(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.2,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static TextStyle get heading => GoogleFonts.sora(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.3,
  );

  /// Numeric variant for KPI display with tabular figures
  static TextStyle get headingNumeric => GoogleFonts.sora(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.3,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static TextStyle get subheading => GoogleFonts.dmSans(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
    height: 1.3,
  );

  static TextStyle get body => GoogleFonts.dmSans(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.inkSecondary,
    height: 1.5,
  );

  static TextStyle get bodySmall => GoogleFonts.dmSans(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.inkSecondary,
    height: 1.5,
  );

  static TextStyle get label => GoogleFonts.dmSans(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.inkSecondary,
    height: 1.4,
  );

  static TextStyle get caption => GoogleFonts.dmSans(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: AppColors.inkSecondary,
    height: 1.4,
  );

  static TextStyle get code => GoogleFonts.jetBrainsMono(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.inkSecondary,
    height: 1.4,
  );

  /// Numeric variant for tabular figures
  static TextStyle get codeNumeric => GoogleFonts.jetBrainsMono(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.inkSecondary,
    height: 1.4,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static TextStyle get codeSmall => GoogleFonts.jetBrainsMono(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: AppColors.inkMuted,
    height: 1.4,
  );

  static TextStyle get button => GoogleFonts.dmSans(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.white,
    height: 1,
  );

  static TextStyle get buttonSecondary => GoogleFonts.dmSans(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.inkSecondary,
    height: 1,
  );

  static TextStyle get link => GoogleFonts.dmSans(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.primary,
    decoration: TextDecoration.underline,
    decorationColor: AppColors.primary,
    height: 1.5,
  );

  // ── Aliases ──────────────────────────────────────────────────
  static TextStyle get greeting => heading;
  static TextStyle get h1 => display;
  static TextStyle get h2 => heading;
  static TextStyle get h3 => subheading;
  static TextStyle get h4 => subheading;
  static TextStyle get mono => code;
  static TextStyle get bodyLg => body;
  static TextStyle get bodyMd => body;
  static TextStyle get bodySm => caption;
  static TextStyle get buttonLg => button;
  static TextStyle get buttonMd => button;
  static TextStyle get heading1 => display;
  static TextStyle get heading2 => heading;
  static TextStyle get heading3 => subheading;
  static TextStyle get heading4 => subheading;
  // ignore: non_constant_identifier_names
  static TextStyle get bodyText1 => body;
  // ignore: non_constant_identifier_names
  static TextStyle get bodyText2 => body;

  // ── Numeric KPI aliases ───────────────────────────────────────
  /// Numeric variant for large KPIs (display numeric)
  static TextStyle get kpiLarge => displayXlNumeric;

  /// Numeric variant for medium KPIs (display numeric)
  static TextStyle get kpiMedium => displayNumeric;

  /// Numeric variant for small KPIs (heading numeric)
  static TextStyle get kpiSmall => headingNumeric;
}
