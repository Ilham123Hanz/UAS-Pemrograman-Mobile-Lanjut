import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/app_colors.dart';
import '../../core/formatters.dart';
import '../../services/auth_service.dart' show ApiException;
import '../../services/profile_service.dart';
import '../../widgets/profile_avatar.dart';

/// Form "Ubah Profil" (route '/profile/edit', menerima ProfileData lewat
/// arguments). Hanya field yang berubah yang dikirim lewat PUT /profile.
/// Setelah berhasil, kembali dengan hasil `true` agar halaman sebelumnya
/// memuat ulang data (GET /profile) dan cache lokal ikut diperbarui.
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _fullName = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _province = TextEditingController();
  final _postal = TextEditingController();

  late ProfileData _data;
  String? _gender;
  DateTime? _birth;
  bool _inited = false;
  bool _saving = false;
  bool _uploading = false;
  bool _avatarChanged = false;
  String? _avatarUrl;

  DateTime? _parseDate(String? s) {
    if (s == null || s.length < 10) return null;
    return DateTime.tryParse(s.substring(0, 10));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inited) return;
    _inited = true;
    _data = ModalRoute.of(context)!.settings.arguments as ProfileData;
    _name.text = _data.name == '-' ? '' : _data.name;
    _phone.text = _data.phone ?? '';
    _fullName.text = _data.fullName ?? '';
    _address.text = _data.address ?? '';
    _city.text = _data.city ?? '';
    _province.text = _data.province ?? '';
    _postal.text = _data.postalCode ?? '';
    _gender = (_data.gender == 'male' || _data.gender == 'female')
        ? _data.gender
        : null;
    _birth = _parseDate(_data.birthDate);
    _avatarUrl = _data.avatar;
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _fullName, _address, _city, _province, _postal]) {
      c.dispose();
    }
    super.dispose();
  }

  void _msg(String text, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(text),
      backgroundColor: error ? brandRedDark : null,
      behavior: SnackBarBehavior.floating,
    ));
  }

  Future<void> _changePhoto() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 1024, imageQuality: 85);
    if (picked == null) return;
    setState(() => _uploading = true);
    try {
      final bytes = await picked.readAsBytes();
      if (bytes.length > 2 * 1024 * 1024) {
        _msg('Ukuran foto maksimal 2 MB', error: true);
        return;
      }
      final name = picked.name.isNotEmpty ? picked.name : 'avatar.jpg';
      final url = await ProfileService.uploadAvatar(bytes, name);
      if (!mounted) return;
      setState(() {
        _avatarUrl = url != null ? '$url?t=${DateTime.now().millisecondsSinceEpoch}' : null;
        _avatarChanged = true;
      });
      _msg('Foto profil diperbarui');
    } on SessionExpiredException {
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
    } on ApiException catch (e) {
      _msg(e.message, error: true);
    } catch (_) {
      _msg('Gagal mengunggah foto', error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _removePhoto() async {
    setState(() => _uploading = true);
    try {
      await ProfileService.deleteAvatar();
      if (!mounted) return;
      setState(() {
        _avatarUrl = null;
        _avatarChanged = true;
      });
      _msg('Foto profil dihapus');
    } on ApiException catch (e) {
      _msg(e.message, error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Widget _photoSection() => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                ProfileAvatar(name: _name.text, url: _avatarUrl, radius: 48),
                if (_uploading)
                  const SizedBox(
                    width: 96,
                    height: 96,
                    child: CircularProgressIndicator(strokeWidth: 3, color: brandBlue),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: _uploading ? null : _changePhoto,
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: const Text('Ganti Foto'),
                ),
                if (_avatarUrl != null)
                  TextButton(
                    onPressed: _uploading ? null : _removePhoto,
                    child: Text('Hapus', style: TextStyle(color: brandRed)),
                  ),
              ],
            ),
          ],
        ),
      );

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _birth ?? DateTime(2000, 1, 1),
      firstDate: DateTime(1940),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _birth = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    // Kumpulkan hanya field yang berubah dan tidak kosong
    final changes = <String, dynamic>{};
    void put(String key, String newVal, String? old) {
      final v = newVal.trim();
      if (v.isNotEmpty && v != (old ?? '')) changes[key] = v;
    }

    put('name', _name.text, _data.name == '-' ? '' : _data.name);
    put('phone', _phone.text, _data.phone);
    put('full_name', _fullName.text, _data.fullName);
    put('address', _address.text, _data.address);
    put('city', _city.text, _data.city);
    put('province', _province.text, _data.province);
    put('postal_code', _postal.text, _data.postalCode);
    if (_gender != null && _gender != _data.gender) changes['gender'] = _gender;
    if (_birth != null) {
      final iso = toIsoDate(_birth!);
      final old = _data.birthDate == null || _data.birthDate!.length < 10
          ? ''
          : _data.birthDate!.substring(0, 10);
      if (iso != old) changes['birth_date'] = iso;
    }

    final messenger = ScaffoldMessenger.of(context);
    if (changes.isEmpty && _avatarChanged) {
      Navigator.of(context).pop(true);
      return;
    }
    if (changes.isEmpty) {
      messenger.showSnackBar(const SnackBar(
        content: Text('Tidak ada perubahan'),
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }

    setState(() => _saving = true);
    try {
      await ProfileService.updateProfile(changes);
      if (!mounted) return;
      messenger.showSnackBar(const SnackBar(
        content: Text('Profil berhasil diperbarui'),
        behavior: SnackBarBehavior.floating,
      ));
      Navigator.of(context).pop(true);
    } on SessionExpiredException {
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(
        content: Text(e.message),
        backgroundColor: brandRedDark,
        behavior: SnackBarBehavior.floating,
      ));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _deco(String label) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      border: border(const Color(0xFFDDDDDD)),
      enabledBorder: border(const Color(0xFFDDDDDD)),
      focusedBorder: border(brandBlue, 1.5),
      floatingLabelStyle: const TextStyle(color: brandBlue),
    );
  }

  Widget _field(
    String label,
    TextEditingController c, {
    TextInputType? type,
    String? Function(String?)? validator,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: c,
          keyboardType: type,
          decoration: _deco(label),
          validator: validator,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5F9),
      appBar: AppBar(
        backgroundColor: brandBlue,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
        title: const Text('Ubah Profil',
            style: TextStyle(
                fontWeight: FontWeight.bold, color: Colors.white)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            _photoSection(),
            _field('Nama', _name,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null),
            _field('Nama Lengkap', _fullName),
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: _deco('Tanggal Lahir').copyWith(
                    suffixIcon: const Icon(Icons.calendar_today, size: 20),
                  ),
                  child: Text(
                    _birth == null ? 'Pilih tanggal' : formatTanggal(toIsoDate(_birth!)),
                    style: TextStyle(
                      fontSize: 16,
                      color: _birth == null
                          ? const Color(0xFF999999)
                          : const Color(0xFF222222),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: DropdownButtonFormField<String>(
                initialValue: _gender,
                decoration: _deco('Jenis Kelamin'),
                items: const [
                  DropdownMenuItem(value: 'male', child: Text('Laki-laki')),
                  DropdownMenuItem(value: 'female', child: Text('Perempuan')),
                ],
                onChanged: (v) => setState(() => _gender = v),
              ),
            ),
            _field('Nomor HP', _phone,
                type: TextInputType.phone,
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  if (!RegExp(r'^\d{8,15}$').hasMatch(t)) {
                    return 'Nomor HP 8-15 digit angka';
                  }
                  return null;
                }),
            _field('Alamat', _address),
            _field('Kota', _city),
            _field('Provinsi', _province),
            _field('Kode Pos', _postal,
                type: TextInputType.number,
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  if (!RegExp(r'^\d{5}$').hasMatch(t)) {
                    return 'Kode pos 5 digit angka';
                  }
                  return null;
                }),
            const SizedBox(height: 6),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: brandRed,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFF9A9A9A),
                  disabledForegroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Text('Simpan',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
