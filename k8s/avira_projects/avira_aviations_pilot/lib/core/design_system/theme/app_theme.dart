import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'app_dimensions.dart';
import 'app_text_styles.dart';

class AppTheme {
  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,

    // ── Core ───────────────────────────────────────────────────
    primaryColor: AppColors.brand,
    scaffoldBackgroundColor: AppColors.canvas,

    colorScheme: const ColorScheme.light(
      primary: AppColors.brand,
      onPrimary: AppColors.canvas,
      secondary: AppColors.inkSecondary,
      onSecondary: AppColors.canvas,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      error: AppColors.error,
      onError: AppColors.canvas,
      outline: AppColors.border,
    ),

    // ── Typography ─────────────────────────────────────────────
    textTheme: TextTheme(
      displayLarge: AppTextStyles.display,
      displayMedium: AppTextStyles.h1,
      displaySmall: AppTextStyles.h2,
      headlineMedium: AppTextStyles.h3,
      bodyLarge: AppTextStyles.body,
      bodyMedium: AppTextStyles.bodySmall,
      bodySmall: AppTextStyles.caption,
      labelLarge: AppTextStyles.button,
      labelSmall: AppTextStyles.label,
    ),

    // ── App Bar ────────────────────────────────────────────────
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: AppTextStyles.h2,
      iconTheme: const IconThemeData(color: AppColors.ink, size: 22),
      actionsIconTheme: const IconThemeData(color: AppColors.ink, size: 22),
      shape: const Border(
        bottom: BorderSide(color: AppColors.border, width: 1),
      ),
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    ),

    // ── Cards ──────────────────────────────────────────────────
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        side: const BorderSide(color: AppColors.border, width: 1),
      ),
    ),

    // ── Inputs ─────────────────────────────────────────────────
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceDim,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16.0,
        vertical: 14.0,
      ),
      hintStyle: AppTextStyles.body.copyWith(color: AppColors.inkSubtle),
      labelStyle: AppTextStyles.label,
      floatingLabelStyle: AppTextStyles.label.copyWith(color: AppColors.brand),
      errorStyle: AppTextStyles.caption.copyWith(color: AppColors.error),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        borderSide: const BorderSide(
          color: AppColors.border,
          width: AppDimensions.borderThin,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        borderSide: const BorderSide(
          color: AppColors.brand,
          width: AppDimensions.borderMedium,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        borderSide: const BorderSide(
          color: AppColors.error,
          width: AppDimensions.borderThin,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        borderSide: const BorderSide(
          color: AppColors.error,
          width: AppDimensions.borderMedium,
        ),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        borderSide: BorderSide(color: AppColors.border.withValues(alpha: 0.5)),
      ),
    ),

    // ── Buttons ────────────────────────────────────────────────
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.brand,
        foregroundColor: AppColors.canvas,
        elevation: 0,
        shadowColor: Colors.transparent,
        textStyle: AppTextStyles.button,
        minimumSize: const Size(double.infinity, AppDimensions.buttonHeightMd),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.inkSecondary,
        side: const BorderSide(
          color: AppColors.borderStrong,
          width: AppDimensions.borderThin,
        ),
        textStyle: AppTextStyles.buttonSecondary,
        minimumSize: const Size(double.infinity, AppDimensions.buttonHeightMd),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        ),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.brand,
        textStyle: AppTextStyles.button.copyWith(color: AppColors.brand),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        ),
      ),
    ),

    // ── Bottom Nav ─────────────────────────────────────────────
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.brand,
      unselectedItemColor: AppColors.inkMuted,
      selectedLabelStyle: AppTextStyles.label.copyWith(
        fontSize: 10,
        color: AppColors.brand,
      ),
      unselectedLabelStyle: AppTextStyles.label.copyWith(
        fontSize: 10,
        color: AppColors.inkMuted,
      ),
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),

    // ── Dividers ───────────────────────────────────────────────
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),

    // ── Icons ──────────────────────────────────────────────────
    iconTheme: const IconThemeData(
      color: AppColors.inkSecondary,
      size: AppDimensions.iconMd,
    ),

    // ── Tab Bar ────────────────────────────────────────────────
    tabBarTheme: TabBarThemeData(
      labelColor: AppColors.brand,
      unselectedLabelColor: AppColors.inkMuted,
      labelStyle: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
      unselectedLabelStyle: AppTextStyles.body,
      indicator: const UnderlineTabIndicator(
        borderSide: BorderSide(color: AppColors.brand, width: 2),
      ),
    ),

    // ── Checkbox ───────────────────────────────────────────────
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppColors.brand;
        return Colors.transparent;
      }),
      checkColor: WidgetStateProperty.all(AppColors.canvas),
      side: const BorderSide(color: AppColors.border, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),

    // ── Switch ─────────────────────────────────────────────────
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppColors.brand;
        return AppColors.surfaceLow;
      }),
      thumbColor: WidgetStateProperty.all(AppColors.surface),
    ),

    // ── Chip ───────────────────────────────────────────────────
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surfaceDim,
      selectedColor: AppColors.brandTint,
      labelStyle: AppTextStyles.caption,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        side: const BorderSide(color: AppColors.border),
      ),
    ),

    // ── Dialog ─────────────────────────────────────────────────
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      elevation: AppDimensions.elevationMd,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
      ),
      titleTextStyle: AppTextStyles.h2,
      contentTextStyle: AppTextStyles.body,
    ),

    // ── SnackBar ───────────────────────────────────────────────
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.ink,
      contentTextStyle: AppTextStyles.body.copyWith(color: AppColors.canvas),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
      ),
    ),

    // ── Bottom Sheet ───────────────────────────────────────────
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      modalBackgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusXl),
        ),
      ),
      showDragHandle: true,
      dragHandleColor: AppColors.border,
    ),

    // ── ListTile ───────────────────────────────────────────────
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.radiusMd,
        vertical: 4,
      ),
      iconColor: AppColors.inkMuted,
      titleTextStyle: AppTextStyles.body.copyWith(
        fontWeight: FontWeight.w500,
        color: AppColors.ink,
      ),
      subtitleTextStyle: AppTextStyles.caption.copyWith(
        color: AppColors.inkMuted,
      ),
    ),
  );
}
