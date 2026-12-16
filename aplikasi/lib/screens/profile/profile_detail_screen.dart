// lib/screens/profile/profile_detail_screen.dart
import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../services/profile_service.dart';
import '../../widgets/brand_background.dart';
import '../../widgets/profile_avatar.dart';

/// Halaman "Profil Saya" (route '/profile/detail'): rincian data profil.
/// Tombol Ubah membuka form edit ('/profile/edit').
class ProfileDetailScreen extends StatefulWidget {
  const ProfileDetailScreen({super.key});

  @override
  State<ProfileDetailScreen> createState() => _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends State<ProfileDetailScreen> {
  late Future<ProfileData> _future = ProfileService.getProfile();
  bool _redirecting = false;

  void _reload() => setState(() => _future = ProfileService.getProfile());

  void _goLogin() {
    if (_redirecting) return;
    _redirecting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
    });
  }

  Future<void> _edit(ProfileData d) async {
    final changed =
        await Navigator.of(context).pushNamed<bool>('/profile/edit', arguments: d);
    if (changed == true && mounted) _reload();
  }

  void _soon(String what) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$what segera hadir'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _header(ProfileData d) {
    final top = MediaQuery.of(context).padding.top;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        SizedBox(
          height: top + 140,
          width: double.infinity,
          child: const BrandBackground(
            redAccentOnTop: true,
            child: SizedBox.expand(),
          ),
        ),
        Positioned(
          top: top + 4,
          left: 4,
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        Positioned(
          top: top + 14,
          left: 0,
          right: 0,
          child: const Center(
            child: Text(
              'Profil Saya',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -52,
          child: Stack(
            children: [
              ProfileAvatar(name: d.name, url: d.avatar, radius: 50),
              Positioned(
                right: 2,
                bottom: 2,
                child: InkWell(
                  onTap: () => _soon('Ganti foto profil'),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: brandRed,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.camera_alt,
                        color: Colors.white, size: 20),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(String label, String value, {String? note, bool last = false}) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 112,
                  child: Text(label,
                      style: const TextStyle(
                          color: Color(0xFF8A8A8A), fontSize: 14.5)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(value,
                          textAlign: TextAlign.end,
                          style: const TextStyle(fontSize: 15.5)),
                      if (note != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(note,
                              style: const TextStyle(
                                  color: Color(0xFF9A9A9A), fontSize: 12.5)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (!last) const Divider(height: 1),
        ],
      );

  Widget _section(String title, VoidCallback onEdit, List<Widget> rows) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 16.5, fontWeight: FontWeight.bold)),
              ),
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit, size: 18),
                label: const Text('Ubah'),
                style: TextButton.styleFrom(foregroundColor: brandBlue),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 12,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(children: rows),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5F9),
      body: FutureBuilder<ProfileData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(
                child: CircularProgressIndicator(color: brandBlue));
          }
          if (snap.hasError) {
            final e = snap.error;
            if (e is SessionExpiredException) {
              _goLogin();
              return const SizedBox.shrink();
            }
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(e.toString(), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _reload,
                      child: const Text('Coba lagi'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Kembali'),
                    ),
                  ],
                ),
              ),
            );
          }

          final d = snap.data!;
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              _header(d),
              const SizedBox(height: 62),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _section('Info Profil', () => _edit(d), [
                      _row('Nama', d.name),
                      _row('Nama Lengkap', orDash(d.fullName)),
                      _row('Tanggal Lahir', formatTanggal(d.birthDate)),
                      _row('Jenis Kelamin', labelGender(d.gender)),
                      _row('Alamat', orDash(d.address)),
                      _row('Kota', orDash(d.city)),
                      _row('Provinsi', orDash(d.province)),
                      _row('Kode Pos', orDash(d.postalCode), last: true),
                    ]),
                    const SizedBox(height: 18),
                    _section('Nomor HP & Email', () => _edit(d), [
                      _row('Nomor HP', orDash(d.phone)),
                      _row('Email', orDash(d.email),
                          note: 'Tidak bisa diubah', last: true),
                    ]),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}