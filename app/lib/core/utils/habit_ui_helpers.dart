import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Maps persisted string icon keys to Material icons.
IconData habitIconFromKey(String key) {
  switch (key) {
    case 'code':
      return Icons.code_rounded;
    case 'study':
      return Icons.menu_book_rounded;
    case 'gym':
      return Icons.fitness_center_rounded;
    case 'read':
      return Icons.auto_stories_rounded;
    case 'sleep':
      return Icons.bedtime_rounded;
    case 'water':
      return Icons.water_drop_rounded;
    case 'exam':
      return Icons.school_rounded;
    default:
      return Icons.check_circle_outline_rounded;
  }
}

/// Parses a `#RRGGBB` hex string safely, falling back to brand emerald.
Color habitColorFromHex(String hex) {
  final normalized = hex.replaceFirst('#', '').trim();
  if (normalized.length == 6) {
    final value = int.tryParse('FF$normalized', radix: 16);
    if (value != null) return Color(value);
  }
  return AppColors.accent;
}
