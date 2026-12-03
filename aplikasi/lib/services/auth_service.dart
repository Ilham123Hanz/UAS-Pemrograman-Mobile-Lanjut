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

class AuthService {
  /// POST /login. Berhasil -> token disimpan, mengembalikan data user.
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

    Map<String, dynamic> body;
    try {
      body = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('Respon server tidak valid (${res.statusCode})');
    }

    if (res.statusCode == 200 && body['success'] == true) {
      final data = body['data'] as Map<String, dynamic>;
      await TokenStorage.save(data['token'] as String);
      return data['user'] as Map<String, dynamic>;
    }
    throw ApiException(body['message']?.toString() ?? 'Login gagal');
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
