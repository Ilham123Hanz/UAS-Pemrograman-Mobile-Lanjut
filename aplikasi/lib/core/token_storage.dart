// lib/core/token_storage.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Penyimpanan sesi di perangkat memakai shared_preferences:
///  - token login   (kunci 'auth_token')
///  - token expiry  (kunci 'token_expiry')
///  - data user     (kunci 'user_data', disimpan sebagai JSON)
class TokenStorage {
  static const _tokenKey = 'auth_token';
  static const _expiryKey = 'token_expiry';
  static const _userKey = 'user_data';

  // Token expiry duration: 1 day
  static const Duration tokenExpiryDuration = Duration(days: 1);

  // ---------- Token ----------
  static Future<void> save(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    final expiry = DateTime.now().add(tokenExpiryDuration).millisecondsSinceEpoch;
    await prefs.setInt(_expiryKey, expiry);
  }

  static Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<bool> isTokenValid() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) return false;
    
    final expiry = prefs.getInt(_expiryKey);
    if (expiry == null) return false;
    
    final now = DateTime.now().millisecondsSinceEpoch;
    return now < expiry;
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_expiryKey);
  }

  // ---------- Data user ----------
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
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_expiryKey);
    await prefs.remove(_userKey);
  }
}