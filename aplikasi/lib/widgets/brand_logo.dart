// lib/widgets/brand_logo.dart
import 'package:flutter/material.dart';
import '../core/app_colors.dart';

class BrandLogo extends StatelessWidget {
  final double width;
  final double? height;
  final Color? textColor;

  const BrandLogo({
    super.key,
    required this.width,
    this.height,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final h = height ?? width * 0.35;
    final c = textColor ?? Colors.white;
    return SizedBox(
      width: width,
      height: h,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Lingkaran latar
          Container(
            width: h,
            height: h,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [brandRed, brandRedLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: brandRed.withValues(alpha: 0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
          ),
          // Ikon keranjang
          Icon(
            Icons.shopping_basket_rounded,
            size: h * 0.55,
            color: c,
          ),
          // Teks "BelanjaKu"
          Positioned(
            bottom: -h * 0.15,
            child: Text(
              'BelanjaKu',
              style: TextStyle(
                color: c,
                fontSize: width * 0.18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                shadows: [
                  Shadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}