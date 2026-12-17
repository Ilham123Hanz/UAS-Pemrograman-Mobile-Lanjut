// lib/widgets/profile_avatar.dart
import 'package:flutter/material.dart';
import '../core/app_colors.dart';

/// Foto profil bulat; kalau tidak ada / gagal dimuat tampil inisial nama.
class ProfileAvatar extends StatelessWidget {
  final String name;
  final String? url;
  final double radius;

  const ProfileAvatar({
    super.key,
    required this.name,
    this.url,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty && name != '-' ? name[0].toUpperCase() : '?';
    final fallback = Container(
      width: radius * 2,
      height: radius * 2,
      color: brandBlue,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: radius * 0.8,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
    final u = url;
    if (u == null || u.isEmpty) return ClipOval(child: fallback);
    return ClipOval(
      child: Image.network(
        u,
        key: ValueKey(u),
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}
