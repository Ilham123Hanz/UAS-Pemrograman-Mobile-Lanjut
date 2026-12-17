// lib/widgets/product_image.dart
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/app_info.dart';

/// Gambar produk dengan cadangan yang rapi: kalau API tidak mengirim gambar
/// (null) atau gagal dimuat, tampil kotak biru muda dengan ikon + inisial.
class ProductImage extends StatelessWidget {
  final String? url;
  final String name;
  final double? width;
  final double? height;
  final double iconSize;

  const ProductImage({
    super.key,
    required this.url,
    required this.name,
    this.width,
    this.height,
    this.iconSize = 36,
  });

  Widget _placeholder() => Container(
        width: width,
        height: height,
        color: brandBlue.withValues(alpha: 0.08),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shopping_bag_outlined,
                  color: brandBlue.withValues(alpha: 0.55), size: iconSize),
              if (iconSize >= 30 && name.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  name[0].toUpperCase(),
                  style: TextStyle(
                    color: brandBlue.withValues(alpha: 0.55),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    var u = url?.trim();
    if (u == null || u.isEmpty || u == 'null') {
      // API belum punya gambar untuk produk ini -> foto contoh (lihat kDemoProductImages)
      if (!kDemoProductImages || name.isEmpty) return _placeholder();
      u = 'https://picsum.photos/seed/${Uri.encodeComponent(name)}/400/400';
    }
    return Image.network(
      u,
      width: width,
      height: height,
      fit: BoxFit.cover,
      // Di web: kalau server tidak mengirim header CORS, pakai elemen <img> biasa
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : _placeholder(),
      errorBuilder: (_, __, ___) => _placeholder(),
    );
  }
}
