import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/api_config.dart';
import '../core/token_storage.dart';
import 'auth_service.dart' show ApiException;

/// Dilempar saat token tidak ada / ditolak server (401).
class SessionExpiredException extends ApiException {
  SessionExpiredException() : super('Sesi berakhir, silakan login lagi.');
}

/// Gabungan data akun (`user`) dan data profil (`profile`) dari GET /profile.
const _origin = 'https://mola.forloop.my.id';

/// Bentuk URL foto dari field `avatar_url` / `avatar` di respons API.
String? avatarUrlFrom(Map<String, dynamic> m) {
  final url = m['avatar_url']?.toString() ?? '';
  if (url.startsWith('http') && !url.contains('example.com')) return url;
  final path = m['avatar']?.toString() ?? '';
  if (path.isEmpty) return null;
  if (path.startsWith('http')) return path;
  return '$_origin/storage/${path.replaceFirst(RegExp(r'^/'), '')}';
}

class ProfileData {
  final Map<String, dynamic> user;
  final Map<String, dynamic> profile;

  const ProfileData({required this.user, required this.profile});

  String? _s(Map<String, dynamic> m, String key) {
    final v = m[key];
    if (v == null) return null;
    final t = v.toString();
    return t.isEmpty ? null : t;
  }

  String get name => _s(user, 'name') ?? '-';
  String? get email => _s(user, 'email');
  String? get phone => _s(user, 'phone');
  String? get fullName => _s(profile, 'full_name');
  String? get gender => _s(profile, 'gender');
  String? get birthDate => _s(profile, 'birth_date');
  /// URL lengkap foto profil (atau null kalau belum ada).
  String? get avatar => avatarUrlFrom(profile);
  String? get address => _s(profile, 'address');
  String? get city => _s(profile, 'city');
  String? get province => _s(profile, 'province');
  String? get postalCode => _s(profile, 'postal_code');

  List<String?> get _tracked => [
        phone,
        fullName,
        gender,
        birthDate,
        address,
        city,
        province,
        postalCode,
        avatar,
      ];

  int get totalCount => _tracked.length;
  int get filledCount => _tracked.where((e) => e != null).length;
  double get completion => filledCount / totalCount;
}

class ProfileService {
  static Uri get _uri => Uri.parse('${ApiConfig.baseUrl}/profile');

  static Future<String> _token() async {
    final t = await TokenStorage.read();
    if (t == null || t.isEmpty) throw SessionExpiredException();
    return t;
  }

  static String _message(Map<String, dynamic> body) {
    final errors = body['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;
      if (first is List && first.isNotEmpty) return first.first.toString();
      return first.toString();
    }
    return body['message']?.toString() ?? 'Terjadi kesalahan';
  }

  static Future<Map<String, dynamic>> _handle(http.Response res) async {
    if (res.statusCode == 401) {
      await TokenStorage.clear();
      throw SessionExpiredException();
    }
    Map<String, dynamic> body;
    try {
      body = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      if (res.statusCode >= 200 && res.statusCode < 300) return {};
      throw ApiException('Respon server tidak valid (${res.statusCode})');
    }
    final ok = res.statusCode >= 200 &&
        res.statusCode < 300 &&
        body['success'] != false;
    if (ok) return body;
    throw ApiException(_message(body));
  }

  /// GET /profile. Data user juga disimpan ke TokenStorage (cache lokal).
  static Future<ProfileData> getProfile() async {
    final token = await _token();
    final http.Response res;
    try {
      res = await http
          .get(_uri, headers: ApiConfig.headers(token: token))
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server. Cek internet Kamu.');
    }
    final body = await _handle(res);
    final data = (body['data'] as Map?) ?? {};
    final user = Map<String, dynamic>.from((data['user'] as Map?) ?? {});
    final profile = Map<String, dynamic>.from((data['profile'] as Map?) ?? {});
    await TokenStorage.saveUser(user);
    return ProfileData(user: user, profile: profile);
  }

  /// PUT /profile. Kirim hanya field yang berubah (API mendukung partial).
  static Future<void> updateProfile(Map<String, dynamic> fields) async {
    final token = await _token();
    final http.Response res;
    try {
      res = await http
          .put(
            _uri,
            headers: {
              ...ApiConfig.headers(token: token),
              'Content-Type': 'application/json',
            },
            body: jsonEncode(fields),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server. Cek internet Kamu.');
    }
    await _handle(res);
  }

  /// POST /profile/avatar (multipart, field `avatar`). Mengembalikan URL foto baru.
  static Future<String?> uploadAvatar(List<int> bytes, String filename) async {
    final token = await _token();
    final req = http.MultipartRequest('POST', Uri.parse('${ApiConfig.baseUrl}/profile/avatar'))
      ..headers.addAll({
        'Accept': 'application/json',
        'api-key': ApiConfig.apiKey,
        'Authorization': 'Bearer $token',
      })
      ..files.add(http.MultipartFile.fromBytes('avatar', bytes, filename: filename));
    final http.Response res;
    try {
      res = await http.Response.fromStream(
          await req.send().timeout(const Duration(seconds: 30)));
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server. Cek internet Kamu.');
    }
    final body = await _handle(res);
    final data = (body['data'] as Map?) ?? {};
    return avatarUrlFrom(Map<String, dynamic>.from(data));
  }

  /// DELETE /profile/avatar
  static Future<void> deleteAvatar() async {
    final token = await _token();
    final http.Response res;
    try {
      res = await http
          .delete(Uri.parse('${ApiConfig.baseUrl}/profile/avatar'),
              headers: ApiConfig.headers(token: token))
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server. Cek internet Kamu.');
    }
    await _handle(res);
  }
}
