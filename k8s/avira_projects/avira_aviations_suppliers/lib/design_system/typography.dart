import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:avira_aviations_suppliers/design_system/colors.dart';

/// Typography scale for Avira Aviation Suppliers.
///
/// Display : Sora (geometric, authoritative)
/// UI : DM Sans (clean rounded terminals)
/// Mono : JetBrains Mono (order IDs, codes, refs)
abstract final class AppTypography {
  AppTypography._();

  // ---------------------------------------------------------------------------
  // Display XL — KPI metric numbers (Sora)
  // ---------------------------------------------------------------------------
  static TextStyle get displayXl => GoogleFonts.sora(
    fontSize: 36,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.1,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  // ---------------------------------------------------------------------------
  // Display — page-level hero text, dashboard greeting (Sora)
  // ---------------------------------------------------------------------------
  static TextStyle get display => GoogleFonts.sora(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.2,
  );

  // ---------------------------------------------------------------------------
  // Heading — section / card titles (Sora)
  // ---------------------------------------------------------------------------
  static TextStyle get heading => GoogleFonts.sora(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    height: 1.3,
  );

  // ---------------------------------------------------------------------------
  // Subheading — subsection titles, dialog headers (DM Sans)
  // ---------------------------------------------------------------------------
  static TextStyle get subheading => GoogleFonts.dmSans(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
    height: 1.4,
  );

  // ---------------------------------------------------------------------------
  // Body — standard paragraph / list item text
  // ---------------------------------------------------------------------------
  static TextStyle get body => GoogleFonts.dmSans(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.ink,
    height: 1.5,
  );

  // ---------------------------------------------------------------------------
  // Body Muted — secondary / supporting body text
  // ---------------------------------------------------------------------------
  static TextStyle get bodyMuted => GoogleFonts.dmSans(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.inkMuted,
    height: 1.5,
  );

  // ---------------------------------------------------------------------------
  // Body Small — compact secondary copy
  // ---------------------------------------------------------------------------
  static TextStyle get bodySmall => GoogleFonts.dmSans(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.inkMuted,
    height: 1.5,
  );

  // ---------------------------------------------------------------------------
  // Label — chips, tags, overlines (DM Sans)
  // ---------------------------------------------------------------------------
  static TextStyle get label => GoogleFonts.dmSans(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.inkSubtle,
    height: 1.4,
  );

  // ---------------------------------------------------------------------------
  // Caption — timestamps, metadata, helper text
  // ---------------------------------------------------------------------------
  static TextStyle get caption => GoogleFonts.dmSans(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: AppColors.inkSubtle,
    height: 1.4,
  );

  // ---------------------------------------------------------------------------
  // Code — order IDs, reference codes, ICAO / IATA codes
  // ---------------------------------------------------------------------------
  static TextStyle get code => GoogleFonts.jetBrainsMono(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.inkMuted,
    height: 1.4,
  );

  // ---------------------------------------------------------------------------
  // Code Small — compact mono text (table cells, sidebar badges)
  // ---------------------------------------------------------------------------
  static TextStyle get codeSmall => GoogleFonts.jetBrainsMono(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: AppColors.inkSubtle,
    height: 1.4,
  );
}
