// lib/screens/profile/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/app_colors.dart';
import '../../../core/app_info.dart';
import '../../../core/formatters.dart';
import '../../../services/auth_service.dart';
import '../../../services/profile_service.dart';
import '../../../widgets/brand_background.dart';
import '../../../widgets/profile_avatar.dart';

/// Halaman "Akun" (route '/profile'): ringkasan profil, kelengkapan data,
/// dan menu. Data diambil dari GET /profile.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<ProfileData> _future = ProfileService.getProfile();
  bool _redirecting = false;

  static final _cardDeco = BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    boxShadow: const [
      BoxShadow(
        color: Color(0x14000000),
        blurRadius: 14,
        offset: Offset(0, 4),
      ),
    ],
  );

  void _reload() => setState(() => _future = ProfileService.getProfile());

  Future<void> _refresh() async {
    final f = ProfileService.getProfile();
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {}
  }

  void _goLogin() {
    if (_redirecting) return;
    _redirecting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
    });
  }

  Future<void> _openDetail() async {
    await Navigator.of(context).pushNamed('/profile/detail');
    if (mounted) _reload();
  }

  void _soon(String what) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$what segera hadir'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: brandBlue,
      ),
    );
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Yakin ingin keluar dari akun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Keluar', style: TextStyle(color: brandRed)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  // ---------- Bagian-bagian tampilan ----------

  Widget _shortcut(IconData icon, String label) => InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _soon(label),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: brandBlue.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: brandBlue),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: brandBlue,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _profileCard(ProfileData d) => Container(
        decoration: _cardDeco,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            InkWell(
              onTap: _openDetail,
              child: Row(
                children: [
                  ProfileAvatar(name: d.name, url: d.avatar, radius: 30),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          d.email ?? '-',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: textSecondary),
                        ),
                        if (d.phone != null)
                          Text(
                            d.phone!,
                            style: const TextStyle(color: textSecondary),
                          ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: brandBlue),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _shortcut(Icons.shopping_cart_outlined, 'Keranjang'),
                _shortcut(Icons.receipt_long_outlined, 'Pesanan'),
                _shortcut(Icons.confirmation_number_outlined, 'Voucher'),
                _shortcut(Icons.favorite_border, 'Favorit'),
              ],
            ),
          ],
        ),
      );

  Widget _completionCard(ProfileData d) {
    if (d.completion >= 1) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _openDetail,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: brandBlue.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.assignment_ind_outlined,
                size: 38,
                color: brandBlue,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Lengkapi profil Kamu dulu, yuk!',
                      style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: d.completion,
                        minHeight: 8,
                        color: brandBlue,
                        backgroundColor: const Color(0xFFE3E8EE),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${d.filledCount}/${d.totalCount} data terisi',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: brandBlue),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuTile(IconData icon, String title, VoidCallback onTap) => ListTile(
        leading: Icon(icon, color: brandBlue),
        title: Text(title, style: const TextStyle(fontSize: 15.5, color: textPrimary)),
        trailing: const Icon(Icons.chevron_right, color: textTertiary),
        onTap: onTap,
      );

  Widget _menuCard() => Container(
        decoration: _cardDeco,
        margin: const EdgeInsets.only(top: 14),
        child: Column(
          children: [
            _menuTile(Icons.person_outline, 'Profil Saya', _openDetail),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _menuTile(Icons.settings_outlined, 'Pengaturan Akun',
                () => _soon('Pengaturan akun')),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _menuTile(Icons.headset_mic_outlined, 'Pusat Bantuan',
                () => _soon('Pusat bantuan')),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _menuTile(
              Icons.info_outline,
              'Tentang Aplikasi',
              () => showAboutDialog(
                context: context,
                applicationName: kAppName,
                applicationVersion: '1.0.0',
                applicationLegalese: 'UAS Pemrograman Mobile Lanjut',
              ),
            ),
          ],
        ),
      );

  Widget _errorView(String message) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48, color: textTertiary),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: textSecondary)),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _reload,
                style: ElevatedButton.styleFrom(
                  backgroundColor: brandBlue,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Coba lagi'),
              ),
              TextButton(onPressed: _logout, child: const Text('Keluar', style: TextStyle(color: brandBlue))),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: scaffoldBg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 240,
            child: BrandBackground(
              redAccentOnTop: false,
              child: SizedBox.expand(),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(
                  height: 52,
                  child: Center(
                    child: Text(
                      'Akun',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: FutureBuilder<ProfileData>(
                    future: _future,
                    builder: (context, snap) {
                      if (snap.connectionState != ConnectionState.done) {
                        return const Center(
                          child: CircularProgressIndicator(color: brandBlue),
                        );
                      }
                      if (snap.hasError) {
                        final e = snap.error;
                        if (e is SessionExpiredException) {
                          _goLogin();
                          return const SizedBox.shrink();
                        }
                        return _errorView(e.toString());
                      }
                      final d = snap.data!;
                      return RefreshIndicator(
                        onRefresh: _refresh,
                        color: brandBlue,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                          children: [
                            _profileCard(d),
                            _completionCard(d),
                            _menuCard(),
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              onPressed: _logout,
                              icon: const Icon(Icons.logout),
                              label: const Text('Keluar'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: brandRed,
                                side: BorderSide(color: brandRed),
                                minimumSize: const Size.fromHeight(48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}