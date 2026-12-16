import 'dart:async';
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/app_info.dart';
import '../services/auth_service.dart';
import '../widgets/brand_background.dart';
import '../widgets/brand_logo.dart';

/// Login satu layar (email + password): header biru dengan 3 slide yang bisa
/// digeser + kartu putih di bawah.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _pageCtrl = PageController();
  Timer? _autoSlide;
  int _page = 0;
  bool _obscure = true;
  bool _loading = false;

  static const _slideCount = 3;

  // Urutan tampil: 1) Aplikasi Belanja, 2) Pengiriman Instan, 3) Loyalty.
  // Angka = nomor slide di daftar _titles (0=Pengiriman, 1=Loyalty, 2=Aplikasi).
  static const _order = [2, 0, 1];

  bool get _valid =>
      _emailCtrl.text.trim().isNotEmpty && _passCtrl.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _emailCtrl.addListener(() => setState(() {}));
    _passCtrl.addListener(() => setState(() {}));
    // Geser otomatis tiap 4 detik (user juga bisa geser manual).
    _autoSlide = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_pageCtrl.hasClients) return;
      _pageCtrl.animateToPage(
        (_page + 1) % _slideCount,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoSlide?.cancel();
    _pageCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_valid || _loading) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      final user =
          await AuthService.login(_emailCtrl.text.trim(), _passCtrl.text);
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/profile',
        (_) => false,
        arguments: user,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: brandRedDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _fieldDeco(String label, {Widget? suffix}) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      labelText: label,
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFF8F8F8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: border(const Color(0xFFDDDDDD)),
      enabledBorder: border(const Color(0xFFDDDDDD)),
      focusedBorder: border(brandBlue, 1.5),
      floatingLabelStyle: const TextStyle(color: brandBlue),
    );
  }

  // ---------- Header ----------

  Widget _pill(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: const Color(0xFF333333)),
            const SizedBox(width: 6),
            Text(text,
                style: const TextStyle(
                    fontSize: 14, color: Color(0xFF333333))),
          ],
        ),
      );

  Widget _logo() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const BrandLogo(width: 112),
      );

  Widget _dots() => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(_slideCount, (i) {
          final active = i == _page;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? brandRed : Colors.white,
            ),
          );
        }),
      );

  // Lingkaran latar + ikon utama + ikon kecil di sekitarnya (tanpa aset gambar).
  Widget _illustrationFrame({
    required IconData mainIcon,
    Color mainColor = Colors.white,
    required List<Widget> extras,
  }) =>
      SizedBox(
        width: 210,
        height: 170,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.12),
              ),
            ),
            Icon(mainIcon, size: 115, color: mainColor),
            ...extras,
          ],
        ),
      );

  Widget _badge(Widget child, {Color color = const Color(0xFFFFC72C)}) =>
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        child: child,
      );

  Widget _illustration(int i) {
    switch (i) {
      case 0: // Pengiriman Instan
        return _illustrationFrame(
          mainIcon: Icons.delivery_dining,
          extras: [
            Positioned(
              top: 4,
              right: 22,
              child:
                  _badge(const Icon(Icons.bolt, size: 26, color: brandRed)),
            ),
          ],
        );
      case 1: // Loyalty Program
        return _illustrationFrame(
          mainIcon: Icons.shopping_basket,
          mainColor: const Color(0xFFFFC72C),
          extras: [
            Positioned(
              top: 0,
              left: 18,
              child: _badge(
                const Text('B',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Colors.white)),
                color: brandRed,
              ),
            ),
            const Positioned(
              top: 10,
              right: 22,
              child: Icon(Icons.star_rounded,
                  size: 40, color: Color(0xFFFFC72C)),
            ),
            const Positioned(
              bottom: 8,
              right: 8,
              child: Icon(Icons.local_activity,
                  size: 32, color: Color(0xFFFFE08A)),
            ),
          ],
        );
      default: // Aplikasi belanja kebutuhan harian
        return _illustrationFrame(
          mainIcon: Icons.shopping_cart,
          extras: const [
            Positioned(
              top: 6,
              left: 16,
              child: Icon(Icons.local_drink,
                  size: 38, color: Color(0xFF9ED0FF)),
            ),
            Positioned(
              top: 0,
              right: 28,
              child: Icon(Icons.bakery_dining,
                  size: 38, color: Color(0xFFFFC72C)),
            ),
            Positioned(
              bottom: 6,
              left: 24,
              child: Icon(Icons.eco, size: 34, color: Color(0xFF7BD88F)),
            ),
          ],
        );
    }
  }

  static const _titles = [
    'Pengiriman Instan,\nBebas Ongkir',
    'Makin Untung dengan\nLoyalty Program',
    'Aplikasi Belanja\nKebutuhan Harianmu',
  ];

  static const _subtitles = [
    'Nikmati belanja praktis & hemat hanya di $kAppName',
    'Belanja selalu dapat poin, voucher, dan hadiah menarik di $kAppName',
    'Temukan 10.000+ produk pilihan, termasuk item premium dan kemasan besar di Produk Online',
  ];

  Widget _slide(int i) => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _titles[i],
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    height: 1.15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _subtitles[i],
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
                const SizedBox(height: 14),
                _dots(),
                const SizedBox(height: 12),
                _illustration(i),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    return Scaffold(
      body: BrandBackground(
        redAccentOnTop: true,
        child: Column(
          children: [
            // ===== Header biru (slide) =====
            Expanded(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _logo(),
                          const Spacer(),
                          _pill(Icons.local_offer_outlined, 'Promo'),
                          const SizedBox(width: 10),
                          _pill(Icons.storefront_outlined, 'Toko'),
                        ],
                      ),
                      Expanded(
                        child: Visibility(
                          visible: !keyboardOpen,
                          maintainState: true,
                          child: PageView.builder(
                            controller: _pageCtrl,
                            itemCount: _slideCount,
                            onPageChanged: (i) => setState(() => _page = i),
                            itemBuilder: (_, i) => _slide(_order[i]),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Garis merah tipis (mengulang motif biru-merah di logo)
            Container(height: 4, color: brandRed),

            // ===== Kartu putih =====
            Container(
              width: double.infinity,
              color: Colors.white,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Masuk',
                                    style: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF333333))),
                                SizedBox(height: 6),
                                Text(
                                  'Masukkan email dan password\nakun Kamu, ya.',
                                  style: TextStyle(
                                      fontSize: 15,
                                      color: Color(0xFF666666)),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: brandBlue,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.person,
                                color: Colors.white, size: 32),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: _fieldDeco(
                          'Email',
                          suffix: _emailCtrl.text.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.close),
                                  onPressed: _emailCtrl.clear,
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passCtrl,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                        decoration: _fieldDeco(
                          'Password',
                          suffix: IconButton(
                            icon: Icon(_obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _valid && !_loading ? _submit : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: brandRed,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFF9A9A9A),
                            disabledForegroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                          child: _loading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2.5, color: Colors.white),
                                )
                              : const Text('Masuk',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Belum punya akun? ',
                              style: TextStyle(
                                  fontSize: 13.5, color: Color(0xFF666666))),
                          GestureDetector(
                            onTap: () =>
                                Navigator.of(context).pushNamed('/register'),
                            child: const Text('Daftar',
                                style: TextStyle(
                                    fontSize: 13.5,
                                    color: brandRed,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Center(
                        child: Text.rich(
                          TextSpan(
                            style: TextStyle(
                                fontSize: 13, color: Color(0xFF666666)),
                            children: [
                              TextSpan(text: 'Ada kendala? '),
                              TextSpan(
                                text: 'Pusat Bantuan $kAppName',
                                style: TextStyle(
                                    color: brandBlue,
                                    fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
