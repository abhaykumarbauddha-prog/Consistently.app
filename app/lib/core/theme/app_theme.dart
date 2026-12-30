import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Builds Consistently's light and dark Material 3 themes.
abstract final class AppTheme {
  static WidgetStateProperty<Color?> _neutralOverlay(Color baseColor) {
    return WidgetStateProperty.resolveWith<Color?>((Set<WidgetState> states) {
      if (states.contains(WidgetState.pressed)) {
        return baseColor.withValues(alpha: 0.14);
      }
      if (states.contains(WidgetState.hovered)) {
        return baseColor.withValues(alpha: 0.08);
      }
      if (states.contains(WidgetState.focused)) {
        return baseColor.withValues(alpha: 0.10);
      }
      return null;
    });
  }

  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.accent,
      onPrimary: Color(0xFF052016),
      secondary: AppColors.accentStrong,
      onSecondary: Color(0xFF052016),
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkText,
      surfaceContainerLowest: AppColors.darkBg,
      surfaceContainerLow: AppColors.darkBgAlt,
      surfaceContainer: AppColors.darkSurface,
      surfaceContainerHigh: AppColors.darkSurfaceHover,
      outline: AppColors.darkBorderStrong,
      outlineVariant: AppColors.darkBorder,
    );
    final overlay = _neutralOverlay(Colors.white);
    final filledOverlay = _neutralOverlay(Colors.black);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.darkBg,
      fontFamilyFallback: const <String>['Inter', 'SF Pro Text', 'Segoe UI'],
      dividerColor: AppColors.darkBorder,
      hoverColor: Colors.white.withValues(alpha: 0.06),
      focusColor: Colors.white.withValues(alpha: 0.10),
      highlightColor: Colors.white.withValues(alpha: 0.08),
      splashColor: Colors.white.withValues(alpha: 0.10),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkBg,
        foregroundColor: AppColors.darkText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(overlayColor: filledOverlay),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(overlayColor: overlay),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(overlayColor: overlay),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(overlayColor: overlay),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(overlayColor: overlay),
      ),
      switchTheme: SwitchThemeData(
        overlayColor: overlay,
        thumbColor: WidgetStateProperty.resolveWith<Color?>((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.darkTextDim;
          }
          if (states.contains(WidgetState.selected)) {
            return const Color(0xFF052016);
          }
          return AppColors.darkTextMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color?>((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.darkSurface;
          }
          if (states.contains(WidgetState.selected)) {
            return AppColors.accent;
          }
          return AppColors.darkSurfaceHover;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color?>((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return AppColors.darkBorderStrong;
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        hoverColor: Colors.black.withValues(alpha: 0.08),
        focusColor: Colors.black.withValues(alpha: 0.10),
        splashColor: Colors.black.withValues(alpha: 0.12),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusCard),
          side: const BorderSide(color: AppColors.darkBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusControl),
          borderSide: const BorderSide(color: AppColors.darkBorderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusControl),
          borderSide: const BorderSide(color: AppColors.darkBorderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusControl),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.darkBgAlt,
        indicatorColor: AppColors.accentSoft,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: AppColors.darkBgAlt,
        indicatorColor: AppColors.accentSoft,
        selectedIconTheme: IconThemeData(color: AppColors.accent),
        selectedLabelTextStyle: TextStyle(
          color: AppColors.accent,
          fontWeight: FontWeight.w600,
        ),
        unselectedIconTheme: IconThemeData(color: AppColors.darkTextMuted),
        unselectedLabelTextStyle: TextStyle(color: AppColors.darkTextMuted),
      ),
      extensions: const <ThemeExtension<dynamic>>[HeatmapColors.dark],
    );
  }

  static ThemeData get light {
    const colorScheme = ColorScheme.light(
      primary: AppColors.accentStrong,
      onPrimary: Colors.white,
      secondary: AppColors.accent,
      onSecondary: Color(0xFF052016),
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightText,
      surfaceContainerLowest: AppColors.lightBg,
      surfaceContainerLow: AppColors.lightBgAlt,
      surfaceContainer: AppColors.lightSurface,
      surfaceContainerHigh: AppColors.lightSurfaceHover,
      outline: AppColors.lightBorderStrong,
      outlineVariant: AppColors.lightBorder,
    );

    final overlay = _neutralOverlay(AppColors.lightText);
    final filledOverlay = _neutralOverlay(Colors.white);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.lightBg,
      fontFamilyFallback: const <String>['Inter', 'SF Pro Text', 'Segoe UI'],
      dividerColor: AppColors.lightBorder,
      hoverColor: AppColors.lightText.withValues(alpha: 0.05),
      focusColor: AppColors.lightText.withValues(alpha: 0.08),
      highlightColor: AppColors.lightText.withValues(alpha: 0.06),
      splashColor: AppColors.lightText.withValues(alpha: 0.08),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.lightBg,
        foregroundColor: AppColors.lightText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(overlayColor: filledOverlay),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(overlayColor: overlay),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(overlayColor: overlay),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(overlayColor: overlay),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(overlayColor: overlay),
      ),
      switchTheme: SwitchThemeData(
        overlayColor: overlay,
        thumbColor: WidgetStateProperty.resolveWith<Color?>((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.lightTextDim;
          }
          if (states.contains(WidgetState.selected)) {
            return Colors.white;
          }
          return AppColors.lightTextMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color?>((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.lightBgAlt;
          }
          if (states.contains(WidgetState.selected)) {
            return AppColors.accentStrong;
          }
          return AppColors.lightBgAlt;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color?>((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return AppColors.lightBorderStrong;
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        hoverColor: Colors.white.withValues(alpha: 0.12),
        focusColor: Colors.white.withValues(alpha: 0.14),
        splashColor: Colors.white.withValues(alpha: 0.16),
      ),
      cardTheme: CardThemeData(
        color: AppColors.lightSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusCard),
          side: const BorderSide(color: AppColors.lightBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusControl),
          borderSide: const BorderSide(color: AppColors.lightBorderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusControl),
          borderSide: const BorderSide(color: AppColors.lightBorderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusControl),
          borderSide: const BorderSide(
            color: AppColors.accentStrong,
            width: 1.5,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.lightSurface,
        indicatorColor: const Color(0xFFD1FAE5),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: AppColors.lightSurface,
        indicatorColor: Color(0xFFD1FAE5),
        selectedIconTheme: IconThemeData(color: AppColors.accentStrong),
        selectedLabelTextStyle: TextStyle(
          color: AppColors.accentStrong,
          fontWeight: FontWeight.w600,
        ),
        unselectedIconTheme: IconThemeData(color: AppColors.lightTextMuted),
        unselectedLabelTextStyle: TextStyle(color: AppColors.lightTextMuted),
      ),
      extensions: const <ThemeExtension<dynamic>>[HeatmapColors.light],
    );
  }
}
