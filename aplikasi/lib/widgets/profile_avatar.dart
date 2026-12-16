import 'package:flutter/material.dart';
import '../core/app_colors.dart';

/// Foto profil bulat. Kalau belum ada foto, tampil inisial nama.
class ProfileAvatar extends StatelessWidget {
  final String name;
  final String? url;
  final double radius;

  const ProfileAvatar({
    super.key,
    required this.name,
    this.url,
    this.radius = 32,
  });

  @override
  Widget build(BuildContext context) {
    final u = url;
    final ImageProvider? image =
        (u != null && u.startsWith('http')) ? NetworkImage(u) : null;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFFD9E8F5),
        backgroundImage: image,
        child: image != null
            ? null
            : Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: TextStyle(
                  fontSize: radius * 0.9,
                  fontWeight: FontWeight.bold,
                  color: brandBlue,
                ),
              ),
      ),
    );
  }
}
