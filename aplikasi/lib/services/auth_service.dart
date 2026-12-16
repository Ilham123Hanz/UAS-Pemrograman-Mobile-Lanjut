import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/api_config.dart';
import '../core/token_storage.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

/// Error validasi dari server (mis. email sudah dipakai).
/// [fieldErrors] berisi pesan per field: {'email': '...', 'phone': '...'}.
class ValidationException extends ApiException {
  final Map<String, String> fieldErrors;
  ValidationException(super.message, this.fieldErrors);
}

/// Hasil pengecekan sesi di splash screen.
enum SessionStatus {
  loggedOut, // tidak ada token, atau token ditolak server (401/403)
  valid, // token diterima server
  unknown, // ada token tapi server tidak terjangkau (mis. offline)
}

class AuthService {
  static Map<String, dynamic> _decode(http.Response res) {
    try {
      return jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('Respon server tidak valid (${res.statusCode})');
    }
  }

  /// Ubah respons gagal menjadi exception. Format 'errors' mengikuti Laravel:
  /// {"errors": {"email": ["Email sudah dipakai."]}}
  static ApiException _error(Map<String, dynamic> body, String fallback) {
    final errors = body['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final fields = <String, String>{};
      errors.forEach((key, value) {
        if (value is List && value.isNotEmpty) {
          fields[key.toString()] = value.first.toString();
        } else if (value != null) {
          fields[key.toString()] = value.toString();
        }
      });
      if (fields.isNotEmpty) {
        return ValidationException(fields.values.first, fields);
      }
    }
    return ApiException(body['message']?.toString() ?? fallback);
  }

  /// POST /login. Berhasil -> token + data user disimpan.
  static Future<Map<String, dynamic>> login(
      String email, String password) async {
    final http.Response res;
    try {
      res = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/login'),
            headers: {
              ...ApiConfig.headers(),
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server. Cek internet Kamu.');
    }

    final body = _decode(res);
    if (res.statusCode == 200 && body['success'] == true) {
      final data = body['data'] as Map<String, dynamic>;
      final user = data['user'] as Map<String, dynamic>;
      await TokenStorage.save(data['token'] as String);
      await TokenStorage.saveUser(user);
      return user;
    }
    throw _error(body, 'Login gagal');
  }

  /// POST /register. Respons sukses berisi user + token, jadi setelah
  /// daftar user langsung dianggap login (token & data user disimpan).
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    String? phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    final payload = <String, dynamic>{
      'name': name,
      'email': email,
      'password': password,
      'password_confirmation': passwordConfirmation,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    };

    final http.Response res;
    try {
      res = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/register'),
            headers: {
              ...ApiConfig.headers(),
              'Content-Type': 'application/json',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server. Cek internet Kamu.');
    }

    final body = _decode(res);
    final ok = res.statusCode >= 200 &&
        res.statusCode < 300 &&
        body['success'] == true;
    if (ok) {
      final data = (body['data'] as Map?) ?? {};
      final user = Map<String, dynamic>.from((data['user'] as Map?) ?? {});
      final token = data['token'];
      if (token is String && token.isNotEmpty) {
        await TokenStorage.save(token);
        await TokenStorage.saveUser(user);
      }
      return user;
    }
    throw _error(body, 'Registrasi gagal');
  }

  /// Dipanggil splash screen: apakah user masih punya sesi yang sah?
  /// Memakai GET /profile (butuh token) untuk memeriksa token ke server.
  static Future<SessionStatus> checkSession() async {
    final token = await TokenStorage.read();
    if (token == null || token.isEmpty) return SessionStatus.loggedOut;

    try {
      final res = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/profile'),
            headers: ApiConfig.headers(token: token),
          )
          .timeout(const Duration(seconds: 8));

      if (res.statusCode == 401 || res.statusCode == 403) {
        // Token kedaluwarsa / dicabut -> bersihkan sesi
        await TokenStorage.clear();
        return SessionStatus.loggedOut;
      }
      if (res.statusCode == 200) {
        try {
          final body = jsonDecode(res.body) as Map<String, dynamic>;
          final user = (body['data'] as Map?)?['user'];
          if (user is Map) {
            await TokenStorage.saveUser(Map<String, dynamic>.from(user));
          }
        } catch (_) {}
        return SessionStatus.valid;
      }
      return SessionStatus.unknown;
    } catch (_) {
      return SessionStatus.unknown;
    }
  }

  /// POST /logout. Token lokal selalu dihapus, walau request gagal.
  static Future<void> logout() async {
    final token = await TokenStorage.read();
    try {
      if (token != null) {
        await http
            .post(
              Uri.parse('${ApiConfig.baseUrl}/logout'),
              headers: ApiConfig.headers(token: token),
            )
            .timeout(const Duration(seconds: 10));
      }
    } catch (_) {
      // abaikan, tetap logout di sisi aplikasi
    } finally {
      await TokenStorage.clear();
    }
  }
}
