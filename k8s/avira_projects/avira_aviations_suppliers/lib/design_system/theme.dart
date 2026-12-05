import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:avira_aviations_suppliers/design_system/colors.dart';
import 'package:avira_aviations_suppliers/design_system/spacing.dart';
import 'package:avira_aviations_suppliers/design_system/typography.dart';

/// Light [ThemeData] for the Avira Suppliers app.
/// Organic / Natural design language — warm, earthy, grounded.
ThemeData get lightTheme {
  final base = ThemeData(brightness: Brightness.light);

  return base.copyWith(
    brightness: Brightness.light,

    // -------------------------------------------------------------------------
    // Surfaces
    // -------------------------------------------------------------------------
    scaffoldBackgroundColor: AppColors.base,
    canvasColor: AppColors.base,

    // -------------------------------------------------------------------------
    // Color Scheme
    // -------------------------------------------------------------------------
    colorScheme: const ColorScheme.light(
      brightness: Brightness.light,
      primary: AppColors.accent,
      onPrimary: AppColors.onAccent,
      primaryContainer: AppColors.accentSubtle,
      onPrimaryContainer: AppColors.accentMuted,
      secondary: AppColors.purple,
      onSecondary: AppColors.onAccent,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      surfaceContainerHighest: AppColors.surfaceElevated,
      onSurfaceVariant: AppColors.inkMuted,
      outline: AppColors.border,
      outlineVariant: AppColors.borderSubtle,
      error: AppColors.statusCancelled,
      onError: AppColors.onAccent,
      shadow: Color(0x0D0B1826),
    ),

    // -------------------------------------------------------------------------
    // Typography
    // -------------------------------------------------------------------------
    textTheme: GoogleFonts.dmSansTextTheme(base.textTheme).copyWith(
      displayLarge: AppTypography.display,
      titleLarge: AppTypography.heading,
      titleMedium: AppTypography.subheading,
      bodyMedium: AppTypography.body,
      bodySmall: AppTypography.caption,
      labelSmall: AppTypography.label,
    ),

    // -------------------------------------------------------------------------
    // AppBar
    // -------------------------------------------------------------------------
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      iconTheme: IconThemeData(color: AppColors.ink),
      actionsIconTheme: IconThemeData(color: AppColors.inkMuted),
      centerTitle: false,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarBrightness: Brightness.light,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.base,
      ),
    ),

    // -------------------------------------------------------------------------
    // Card
    // -------------------------------------------------------------------------
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
    ),

    // -------------------------------------------------------------------------
    // Input Decoration
    // -------------------------------------------------------------------------
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceElevated,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.tag),
        borderSide: const BorderSide(color: AppColors.border, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.tag),
        borderSide: const BorderSide(color: AppColors.border, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.tag),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.tag),
        borderSide: const BorderSide(
          color: AppColors.statusCancelled,
          width: 1,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.tag),
        borderSide: const BorderSide(
          color: AppColors.statusCancelled,
          width: 1.5,
        ),
      ),
      hintStyle: AppTypography.bodyMuted,
      labelStyle: AppTypography.caption,
      errorStyle: AppTypography.caption.copyWith(
        color: AppColors.statusCancelled,
      ),
      prefixIconColor: AppColors.inkMuted,
      suffixIconColor: AppColors.inkMuted,
    ),

    // -------------------------------------------------------------------------
    // Divider
    // -------------------------------------------------------------------------
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
    dividerColor: AppColors.border,

    // -------------------------------------------------------------------------
    // Icon
    // -------------------------------------------------------------------------
    iconTheme: const IconThemeData(color: AppColors.inkMuted, size: 20),

    // -------------------------------------------------------------------------
    // Chip
    // -------------------------------------------------------------------------
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surfaceElevated,
      selectedColor: AppColors.accentSubtle,
      labelStyle: AppTypography.caption,
      side: const BorderSide(color: AppColors.border, width: 1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
    ),

    // -------------------------------------------------------------------------
    // Dialog
    // -------------------------------------------------------------------------
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.modal),
        side: const BorderSide(color: AppColors.border, width: 1),
      ),
      titleTextStyle: AppTypography.subheading,
      contentTextStyle: AppTypography.bodyMuted,
    ),

    // -------------------------------------------------------------------------
    // Bottom Sheet
    // -------------------------------------------------------------------------
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      modalBackgroundColor: AppColors.surface,
      elevation: 0,
      modalElevation: 0,
      showDragHandle: true,
      dragHandleColor: AppColors.border,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.modal),
        ),
      ),
    ),

    // -------------------------------------------------------------------------
    // Snack Bar
    // -------------------------------------------------------------------------
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.sidebarDark,
      contentTextStyle: AppTypography.body.copyWith(color: AppColors.onDark),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
    ),

    // -------------------------------------------------------------------------
    // Scrollbar
    // -------------------------------------------------------------------------
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(AppColors.border),
      trackColor: WidgetStateProperty.all(AppColors.base),
      radius: const Radius.circular(AppRadius.pill),
      thickness: WidgetStateProperty.all(4),
    ),

    // -------------------------------------------------------------------------
    // List Tile
    // -------------------------------------------------------------------------
    listTileTheme: ListTileThemeData(
      tileColor: Colors.transparent,
      selectedTileColor: AppColors.accentSubtle,
      iconColor: AppColors.inkMuted,
      textColor: AppColors.ink,
      subtitleTextStyle: AppTypography.caption,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
    ),

    // -------------------------------------------------------------------------
    // Popup Menu
    // -------------------------------------------------------------------------
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.surface,
      elevation: 2,
      shadowColor: const Color(0x1A0B1826),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.border, width: 1),
      ),
      textStyle: AppTypography.body,
    ),

    // -------------------------------------------------------------------------
    // Switch
    // -------------------------------------------------------------------------
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppColors.onAccent;
        return AppColors.inkSubtle;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppColors.accent;
        return AppColors.border;
      }),
    ),
  );
}

// Keep legacy alias so existing references compile.
ThemeData get darkTheme => lightTheme;
