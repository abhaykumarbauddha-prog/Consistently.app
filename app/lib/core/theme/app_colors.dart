import 'package:flutter/material.dart';

/// Shared design tokens matching `consistentlyapp.vercel.app` (`styles.css`).
abstract final class AppColors {
  // Dark theme palette (default brand look)
  static const Color darkBg = Color(0xFF0A0C0F);
  static const Color darkBgAlt = Color(0xFF0F1217);
  static const Color darkSurface = Color(0xFF141820);
  static const Color darkSurfaceHover = Color(0xFF1A202B);
  static const Color darkBorder = Color(0x14FFFFFF); // rgba(255,255,255,0.08)
  static const Color darkBorderStrong = Color(
    0x24FFFFFF,
  ); // rgba(255,255,255,0.14)
  static const Color darkText = Color(0xFFF3F5F8);
  static const Color darkTextMuted = Color(0xFF9AA4B2);
  static const Color darkTextDim = Color(0xFF6F7A8A);

  // Light theme palette
  static const Color lightBg = Color(0xFFF6F8FA);
  static const Color lightBgAlt = Color(0xFFEEF2F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceHover = Color(0xFFF1F5F9);
  static const Color lightBorder = Color(0x140F172A);
  static const Color lightBorderStrong = Color(0x240F172A);
  static const Color lightText = Color(0xFF0F172A);
  static const Color lightTextMuted = Color(0xFF475569);
  static const Color lightTextDim = Color(0xFF64748B);

  // Brand accents
  static const Color accent = Color(0xFF34D399);
  static const Color accentStrong = Color(0xFF10B981);
  static const Color accentSoft = Color(0x2434D399); // rgba(52,211,153,0.14)
  static const Color accentBorder = Color(0x5234D399); // rgba(52,211,153,0.32)

  // 8 curated habit colors (distinct in both light and dark modes)
  static const List<Color> habitColors = <Color>[
    Color(0xFF34D399), // Emerald
    Color(0xFF38BDF8), // Sky
    Color(0xFF818CF8), // Indigo
    Color(0xFFF472B6), // Pink
    Color(0xFFFB923C), // Orange
    Color(0xFFFACC15), // Amber
    Color(0xFF2DD4BF), // Teal
    Color(0xFFA78BFA), // Violet
  ];

  // Shared radii from landing page tokens
  static const double radiusCard = 14;
  static const double radiusControl = 10;
  static const double radiusHeatmapCell = 4;
}

/// Color-blind-safe 5-level heatmap scale (distinguishable by luminance + hue).
///
/// Uses a blue-teal sequential progression inspired by Okabe-Ito palettes so
/// levels stay legible under deuteranopia, protanopia, and tritanopia.
@immutable
class HeatmapColors extends ThemeExtension<HeatmapColors> {
  const HeatmapColors({
    required this.level0,
    required this.level1,
    required this.level2,
    required this.level3,
    required this.level4,
    required this.missed,
    required this.unscheduled,
  });

  final Color level0;
  final Color level1;
  final Color level2;
  final Color level3;
  final Color level4;
  final Color missed;
  final Color unscheduled;

  static const HeatmapColors dark = HeatmapColors(
    level0: Color(0xFF1B212C),
    level1: Color(0xFF1E3A5F),
    level2: Color(0xFF1D6F91),
    level3: Color(0xFF26A69A),
    level4: Color(0xFF64E2B7),
    missed: Color(0xFF3A2328),
    unscheduled: Color(0xFF12161D),
  );

  static const HeatmapColors light = HeatmapColors(
    level0: Color(0xFFE5EAF0),
    level1: Color(0xFFB3DCF2),
    level2: Color(0xFF56B4E9),
    level3: Color(0xFF0072B2),
    level4: Color(0xFF004B75),
    missed: Color(0xFFF8D7DA),
    unscheduled: Color(0xFFF1F5F9),
  );

  List<Color> get levels => <Color>[level0, level1, level2, level3, level4];

  @override
  HeatmapColors copyWith({
    Color? level0,
    Color? level1,
    Color? level2,
    Color? level3,
    Color? level4,
    Color? missed,
    Color? unscheduled,
  }) {
    return HeatmapColors(
      level0: level0 ?? this.level0,
      level1: level1 ?? this.level1,
      level2: level2 ?? this.level2,
      level3: level3 ?? this.level3,
      level4: level4 ?? this.level4,
      missed: missed ?? this.missed,
      unscheduled: unscheduled ?? this.unscheduled,
    );
  }

  @override
  HeatmapColors lerp(ThemeExtension<HeatmapColors>? other, double t) {
    if (other is! HeatmapColors) return this;
    return HeatmapColors(
      level0: Color.lerp(level0, other.level0, t)!,
      level1: Color.lerp(level1, other.level1, t)!,
      level2: Color.lerp(level2, other.level2, t)!,
      level3: Color.lerp(level3, other.level3, t)!,
      level4: Color.lerp(level4, other.level4, t)!,
      missed: Color.lerp(missed, other.missed, t)!,
      unscheduled: Color.lerp(unscheduled, other.unscheduled, t)!,
    );
  }
}
