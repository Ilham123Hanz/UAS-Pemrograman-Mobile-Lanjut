import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/app_info.dart';

/// Logo BelanjaKu dari [kLogoAsset].
///
/// File logo berupa kanvas persegi dengan banner di tengah dan area putih
/// di atas-bawahnya. [compact] = true memotong area putih itu sehingga yang
/// tampil hanya banner. Kalau tinggi banner terpotong/kurang pas, ubah
/// [_bannerHeightFactor] (0.34 = 34% dari tinggi gambar).
///
/// Kalau file logo tidak ditemukan, tampil teks [kAppName] sebagai cadangan.
class BrandLogo extends StatelessWidget {
  final double width;
  final bool compact;

  const BrandLogo({super.key, required this.width, this.compact = true});

  static const _bannerHeightFactor = 0.34;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      kLogoAsset,
      width: width,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => SizedBox(
        width: width,
        height: width,
        child: Center(
          // FittedBox mengecilkan teks agar muat dalam satu baris
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: const Text(
              kAppName,
              maxLines: 1,
              style: TextStyle(
                color: brandBlue,
                fontSize: 32,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ),
      ),
    );

    if (!compact) return image;
    return ClipRect(
  child: Align(
    alignment: Alignment.centerLeft, 
    widthFactor: 1,                  
    heightFactor: _bannerHeightFactor,
    child: image,
  ),
);
  }
}
