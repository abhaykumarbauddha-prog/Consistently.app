import 'package:flutter/material.dart';

/// Theme-aware Consistently brand logo that automatically switches between the
/// dark and light variants based on `Theme.of(context).brightness` (so it
/// respects Dark, Light, and System theme settings).
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 32, this.borderRadius = 8});

  final double size;
  final double borderRadius;

  static const String darkAsset = 'assets/brand/icon_dark.png';
  static const String lightAsset = 'assets/brand/icon_light.png';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.asset(
        isDark ? darkAsset : lightAsset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        semanticLabel: 'Consistently logo',
      ),
    );
  }
}
