// lib/screens/splash_screen.dart
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/app_info.dart';
import '../core/token_storage.dart';
import '../services/auth_service.dart';
import '../widgets/brand_background.dart';
import '../widgets/brand_logo.dart';

/// Splash: latar biru bergradien + logo BelanjaKu, minimal 2 detik. Sambil
/// menunggu, aplikasi memeriksa sesi:
///  - sudah login & token sah (belum kadaluarsa 1 hari) -> langsung ke '/dashboard'
///  - token kadaluarsa / tidak valid -> hapus token, ke '/login'
///  - belum login / token ditolak -> ke '/login'
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final minDelay = Future.delayed(const Duration(seconds: 2));
    final status = await AuthService.checkSession();
    await minDelay;
    if (!mounted) return;

    if (status == SessionStatus.loggedOut) {
      Navigator.of(context).pushReplacementNamed('/login');
    } else if (status == SessionStatus.valid) {
      final user = await TokenStorage.readUser();
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/dashboard', arguments: user);
    } else {
      // unknown (offline tapi masih ada token lokal) - coba navigasi ke dashboard
      final user = await TokenStorage.readUser();
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed('/dashboard', arguments: user);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final logoWidth = (w * 0.72).clamp(200.0, 340.0).toDouble();

    return Scaffold(
      body: BrandBackground(
        colors: const [brandBlue, brandNavy],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Logo di dalam kartu putih supaya menonjol di atas latar biru
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: BrandLogo(width: logoWidth),
              ),
              const SizedBox(height: 22),
              const Text(
                kAppTagline,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 30),
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}