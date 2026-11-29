import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_decorations.dart';
import 'app_typography.dart';

/// ============================================================================
/// DQMS ENTERPRISE MATERIAL 3 THEME DATA CONFIGURATION
/// Standardized Dark (Default Command Center) & Light Themes
/// Optimized for Web-First, Desktop, Tablet, and Mobile hybrid platforms.
/// ============================================================================
class AppTheme {
  AppTheme._();

  // ---------------------------------------------------------------------------
  // DARK COMMAND CENTER THEME (DEFAULT OPERATIONAL THEME)
  // ---------------------------------------------------------------------------
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.bgCanvas,
      colorScheme: const ColorScheme.dark(
        surface: AppColors.bgSurface,
        primary: AppColors.brandPrimary,
        secondary: AppColors.brandAccent,
        error: AppColors.statusDeactive,
        onSurface: AppColors.textMain,
        onPrimary: Colors.white,
        outline: AppColors.borderSubtle,
      ),
      textTheme: TextTheme(
        displayLarge: AppTypography.displayLarge,
        displayMedium: AppTypography.displayMedium,
        titleLarge: AppTypography.titleLarge,
        titleMedium: AppTypography.titleMedium,
        titleSmall: AppTypography.titleSmall,
        bodyLarge: AppTypography.bodyLarge,
        bodyMedium: AppTypography.bodyMedium,
        bodySmall: AppTypography.bodySmall,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderMd,
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.bgSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderSm,
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderSubtle,
        space: 1,
        thickness: 1,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.bgHeader,
          borderRadius: AppRadius.borderXs,
          border: Border.all(color: AppColors.borderSubtle),
        ),
        textStyle: AppTypography.bodySmall.copyWith(color: AppColors.textMain),
      ),
      // Web & Desktop Precision Scrollbars
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) {
            return AppColors.brandPrimary.withValues(alpha: 0.6);
          }
          return AppColors.borderSubtle.withValues(alpha: 0.7);
        }),
        trackColor: const WidgetStatePropertyAll(Colors.transparent),
        radius: const Radius.circular(AppRadius.xs),
        thickness: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) return 8.0;
          return 5.0;
        }),
        interactive: true,
      ),
      // Standard Form Input Styling
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bgSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: AppRadius.borderSm,
          borderSide: const BorderSide(color: AppColors.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.borderSm,
          borderSide: const BorderSide(color: AppColors.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.borderSm,
          borderSide: const BorderSide(color: AppColors.brandPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.borderSm,
          borderSide: const BorderSide(color: AppColors.statusDeactive),
        ),
        hintStyle: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
        labelStyle: AppTypography.bodyMedium.copyWith(color: AppColors.textSubtle),
      ),
      // Modern Context Menu & Popups
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.bgSurface,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderMd,
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        textStyle: AppTypography.bodyMedium,
      ),
      // Clean Command Header App Bar
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bgHeader,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: IconThemeData(color: AppColors.textMain, size: 20),
        titleTextStyle: TextStyle(
          color: AppColors.textMain,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      // Modern SnackBar / Toast
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.bgSurfaceHover,
        contentTextStyle: AppTypography.bodyMedium.copyWith(color: AppColors.textMain),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderSm,
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // LIGHT ENTERPRISE THEME (FALLBACK)
  // ---------------------------------------------------------------------------
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBgCanvas,
      colorScheme: const ColorScheme.light(
        surface: AppColors.lightBgSurface,
        primary: AppColors.brandPrimary,
        error: AppColors.statusDeactive,
        onSurface: AppColors.lightTextMain,
        outline: AppColors.lightBorderSubtle,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.lightBorderSubtle,
        space: 1,
        thickness: 1,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) {
            return AppColors.brandPrimary.withValues(alpha: 0.5);
          }
          return AppColors.lightBorderSubtle;
        }),
        radius: const Radius.circular(AppRadius.xs),
        thickness: const WidgetStatePropertyAll(6.0),
      ),
    );
  }
}
