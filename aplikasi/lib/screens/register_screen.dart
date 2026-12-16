import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/app_info.dart';
import '../core/token_storage.dart';
import '../services/auth_service.dart';
import '../widgets/brand_background.dart';
import '../widgets/brand_logo.dart';

/// Registrasi akun baru (POST /register).
/// Berhasil -> token otomatis tersimpan -> langsung ke '/profile'.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();

  bool _hidePass = true;
  bool _hideConfirm = true;
  bool _loading = false;

  // Pesan error dari server per field (mis. email sudah terdaftar)
  Map<String, String> _serverErrors = {};

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _pass, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    _serverErrors = {};
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _loading = true);

    try {
      final user = await AuthService.register(
        name: _name.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        password: _pass.text,
        passwordConfirmation: _confirm.text,
      );
      if (!mounted) return;
      final token = await TokenStorage.read();
      if (!mounted) return;

      if (token != null) {
        messenger.showSnackBar(SnackBar(
          content: Text('Registrasi berhasil. Selamat datang, ${user['name'] ?? ''}!'),
          behavior: SnackBarBehavior.floating,
        ));
        Navigator.of(context).pushNamedAndRemoveUntil(
          '/dashboard',
          (_) => false,
          arguments: user,
        );
      } else {
        messenger.showSnackBar(const SnackBar(
          content: Text('Registrasi berhasil. Silakan masuk.'),
          behavior: SnackBarBehavior.floating,
        ));
        Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
      }
    } on ValidationException catch (e) {
      _serverErrors = e.fieldErrors;
      _formKey.currentState?.validate(); // tampilkan pesan di bawah field
      messenger.showSnackBar(SnackBar(
        content: Text(e.message),
        backgroundColor: brandRedDark,
        behavior: SnackBarBehavior.floating,
      ));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(
        content: Text(e.message),
        backgroundColor: brandRedDark,
        behavior: SnackBarBehavior.floating,
      ));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _deco(String label, {Widget? suffix}) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      labelText: label,
      suffixIcon: suffix,
      filled: true,
      fillColor: const Color(0xFFF8F8F8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border(const Color(0xFFDDDDDD)),
      enabledBorder: border(const Color(0xFFDDDDDD)),
      focusedBorder: border(brandBlue, 1.5),
      errorBorder: border(brandRed),
      focusedErrorBorder: border(brandRed, 1.5),
      floatingLabelStyle: const TextStyle(color: brandBlue),
    );
  }

  Widget _gap() => const SizedBox(height: 14);

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    return Scaffold(
      body: BrandBackground(
        redAccentOnTop: true,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ----- Header -----
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 18, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const BrandLogo(width: 112),
                    ),
                  ],
                ),
              ),
              if (!keyboardOpen)
                const Padding(
                  padding: EdgeInsets.fromLTRB(24, 8, 24, 20),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Daftar Akun',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text('Buat akun $kAppName untuk mulai belanja',
                            style:
                                TextStyle(color: Colors.white, fontSize: 14)),
                      ],
                    ),
                  ),
                )
              else
                const SizedBox(height: 10),

              // ----- Kartu form -----
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextFormField(
                              controller: _name,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              decoration: _deco('Nama'),
                              validator: (v) {
                                final t = (v ?? '').trim();
                                if (t.isEmpty) return 'Nama wajib diisi';
                                if (t.length > 255) return 'Maksimal 255 karakter';
                                return _serverErrors['name'];
                              },
                            ),
                            _gap(),
                            TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: _deco('Email'),
                              validator: (v) {
                                final t = (v ?? '').trim();
                                if (t.isEmpty) return 'Email wajib diisi';
                                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                    .hasMatch(t)) {
                                  return 'Format email tidak valid';
                                }
                                return _serverErrors['email'];
                              },
                            ),
                            _gap(),
                            TextFormField(
                              controller: _phone,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              decoration: _deco('Nomor HP (opsional)'),
                              validator: (v) {
                                final t = (v ?? '').trim();
                                if (t.isNotEmpty &&
                                    !RegExp(r'^\d{8,20}$').hasMatch(t)) {
                                  return 'Nomor HP 8-20 digit angka';
                                }
                                return _serverErrors['phone'];
                              },
                            ),
                            _gap(),
                            TextFormField(
                              controller: _pass,
                              obscureText: _hidePass,
                              textInputAction: TextInputAction.next,
                              decoration: _deco(
                                'Password',
                                suffix: IconButton(
                                  icon: Icon(_hidePass
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined),
                                  onPressed: () =>
                                      setState(() => _hidePass = !_hidePass),
                                ),
                              ),
                              validator: (v) {
                                final t = v ?? '';
                                if (t.isEmpty) return 'Password wajib diisi';
                                if (t.length < 8) {
                                  return 'Password minimal 8 karakter';
                                }
                                return _serverErrors['password'];
                              },
                            ),
                            _gap(),
                            TextFormField(
                              controller: _confirm,
                              obscureText: _hideConfirm,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: _deco(
                                'Konfirmasi Password',
                                suffix: IconButton(
                                  icon: Icon(_hideConfirm
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined),
                                  onPressed: () => setState(
                                      () => _hideConfirm = !_hideConfirm),
                                ),
                              ),
                              validator: (v) {
                                if ((v ?? '').isEmpty) {
                                  return 'Konfirmasi password wajib diisi';
                                }
                                if (v != _pass.text) {
                                  return 'Konfirmasi tidak sama dengan password';
                                }
                                return _serverErrors['password_confirmation'];
                              },
                            ),
                            const SizedBox(height: 22),
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: ElevatedButton(
                                onPressed: _loading ? null : _submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: brandRed,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor:
                                      const Color(0xFF9A9A9A),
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
                                            strokeWidth: 2.5,
                                            color: Colors.white),
                                      )
                                    : const Text('Daftar',
                                        style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold)),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text('Sudah punya akun? ',
                                    style: TextStyle(
                                        fontSize: 13.5,
                                        color: Color(0xFF666666))),
                                GestureDetector(
                                  onTap: () => Navigator.of(context).pop(),
                                  child: const Text('Masuk',
                                      style: TextStyle(
                                          fontSize: 13.5,
                                          color: brandRed,
                                          fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
