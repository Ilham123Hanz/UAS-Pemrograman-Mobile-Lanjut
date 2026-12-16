import 'package:flutter/material.dart';
import '../core/app_colors.dart';

/// Latar bergradien dengan hiasan lingkaran dan ikon belanja samar.
/// Dipakai di splash dan header login supaya tampil seragam.
///
/// Mau mengubah suasana? Ubah [colors] (warna gradien), atau angka alpha
/// di bawah (makin besar = hiasan makin jelas).
class BrandBackground extends StatelessWidget {
  final Widget child;
  final List<Color> colors;
  final AlignmentGeometry begin;
  final AlignmentGeometry end;

  /// true = lingkaran merah di pojok kiri atas, false = di kiri bawah.
  final bool redAccentOnTop;

  const BrandBackground({
    super.key,
    required this.child,
    this.colors = const [brandBlue, brandBlueDark],
    this.begin = Alignment.topCenter,
    this.end = Alignment.bottomCenter,
    this.redAccentOnTop = false,
  });

  Widget _circle(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      );

  Widget _icon(IconData icon, double size, double angle) => Transform.rotate(
        angle: angle,
        child: Icon(icon,
            size: size, color: Colors.white.withValues(alpha: 0.08)),
      );

  @override
  Widget build(BuildContext context) {
    final soft = Colors.white.withValues(alpha: 0.06);
    final red = brandRed.withValues(alpha: 0.35);

    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: begin, end: end, colors: colors),
            ),
          ),
        ),
        // ----- Hiasan (tidak menerima sentuhan) -----
        Positioned.fill(
          child: IgnorePointer(
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned(top: -90, right: -70, child: _circle(280, soft)),
                Positioned(top: 150, left: -100, child: _circle(210, soft)),
                Positioned(bottom: 40, right: -60, child: _circle(190, soft)),
                if (redAccentOnTop)
                  Positioned(top: -110, left: -90, child: _circle(250, red))
                else
                  Positioned(bottom: -110, left: -80, child: _circle(270, red)),
                Positioned(
                    top: 100, right: 36, child: _icon(Icons.shopping_cart, 64, 0.3)),
                Positioned(
                    top: 250, left: 28, child: _icon(Icons.local_offer, 54, -0.3)),
                Positioned(
                    bottom: 200, right: 34, child: _icon(Icons.shopping_bag, 70, 0.2)),
              ],
            ),
          ),
        ),
        child,
      ],
    );
  }
}
