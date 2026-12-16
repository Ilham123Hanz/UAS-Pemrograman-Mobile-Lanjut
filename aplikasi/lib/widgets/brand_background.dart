// lib/widgets/brand_background.dart
import 'package:flutter/material.dart';
import '../core/app_colors.dart';

class BrandBackground extends StatelessWidget {
  final Widget child;
  final List<Color>? colors;
  final AlignmentGeometry begin;
  final AlignmentGeometry end;
  final bool redAccentOnTop;

  const BrandBackground({
    super.key,
    required this.child,
    this.colors,
    this.begin = Alignment.topLeft,
    this.end = Alignment.bottomRight,
    this.redAccentOnTop = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors ?? [brandBlue, brandNavy],
          begin: begin,
          end: end,
        ),
      ),
      child: Stack(
        children: [
          if (redAccentOnTop)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 4,
              child: Container(color: brandRed),
            ),
          child,
        ],
      ),
    );
  }
}