import 'package:consistently/core/theme/app_colors.dart';
import 'package:consistently/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const hovered = <WidgetState>{WidgetState.hovered};

  test(
    'dark theme uses neutral translucent hover overlays for all buttons',
    () {
      final theme = AppTheme.dark;

      for (final overlay in <WidgetStateProperty<Color?>?>[
        theme.outlinedButtonTheme.style?.overlayColor,
        theme.textButtonTheme.style?.overlayColor,
        theme.elevatedButtonTheme.style?.overlayColor,
        theme.iconButtonTheme.style?.overlayColor,
        theme.switchTheme.overlayColor,
      ]) {
        final color = overlay?.resolve(hovered);
        expect(color, isNotNull);
        expect(color!.a, lessThan(0.2));
        expect(
          color.toARGB32() & 0x00FFFFFF,
          isNot(AppColors.accent.toARGB32() & 0x00FFFFFF),
        );
      }

      final filledHover = theme.filledButtonTheme.style?.overlayColor?.resolve(
        hovered,
      );
      expect(filledHover, isNotNull);
      expect(filledHover!.a, lessThan(0.2));
    },
  );

  test(
    'light theme uses neutral translucent hover overlays for all buttons',
    () {
      final theme = AppTheme.light;

      for (final overlay in <WidgetStateProperty<Color?>?>[
        theme.outlinedButtonTheme.style?.overlayColor,
        theme.textButtonTheme.style?.overlayColor,
        theme.elevatedButtonTheme.style?.overlayColor,
        theme.iconButtonTheme.style?.overlayColor,
        theme.switchTheme.overlayColor,
      ]) {
        final color = overlay?.resolve(hovered);
        expect(color, isNotNull);
        expect(color!.a, lessThan(0.2));
        expect(
          color.toARGB32() & 0x00FFFFFF,
          isNot(AppColors.accentStrong.toARGB32() & 0x00FFFFFF),
        );
      }

      final filledHover = theme.filledButtonTheme.style?.overlayColor?.resolve(
        hovered,
      );
      expect(filledHover, isNotNull);
      expect(filledHover!.a, lessThan(0.2));
    },
  );
}
