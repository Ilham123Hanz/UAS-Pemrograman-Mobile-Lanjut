import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Penyimpanan sesi di perangkat memakai shared_preferences:
///  - token login   (kunci 'auth_token')
///  - data user     (kunci 'user_data', disimpan sebagai JSON)
class TokenStorage {
  static const _tokenKey = 'auth_token';
  static const _userKey = 'user_data';

  // ---------- Token ----------
  static Future<void> save(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  static Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  // ---------- Data user ----------
  /// Simpan data user (nama, email, dst). Panggil lagi setiap kali data
  /// berubah, misalnya setelah user selesai mengubah profil (PUT /profile).
  static Future<void> saveUser(Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user));
  }

  static Future<Map<String, dynamic>?> readUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  // ---------- Logout ----------
  /// Hapus token dan data user.
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }
}
