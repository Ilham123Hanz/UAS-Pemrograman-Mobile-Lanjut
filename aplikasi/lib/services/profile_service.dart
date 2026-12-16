// lib/services/profile_service.dart
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../core/api_config.dart';
import '../core/token_storage.dart';
import '../models/user.dart';

class SessionExpiredException implements Exception {}

class ProfileData {
  final int id;
  final String name;
  final String? email;
  final String? phone;
  final String? avatar;
  final String? fullName;
  final String? gender;
  final String? birthDate;
  final String? address;
  final String? city;
  final String? province;
  final String? postalCode;
  final double completion;
  final int filledCount;
  final int totalCount;

  ProfileData({
    required this.id,
    required this.name,
    this.email,
    this.phone,
    this.avatar,
    this.fullName,
    this.gender,
    this.birthDate,
    this.address,
    this.city,
    this.province,
    this.postalCode,
    required this.completion,
    required this.filledCount,
    required this.totalCount,
  });

  factory ProfileData.fromJson(Map<String, dynamic> json) {
    final user = json['user'] ?? json;
    final profile = user['profile'] ?? {};
    final fields = [
      user['name'],
      profile['full_name'],
      profile['birth_date'],
      profile['gender'],
      profile['address'],
      profile['city'],
      profile['province'],
      profile['postal_code'],
    ];
    final filled = fields.where((f) => f != null && f.toString().isNotEmpty).length;
    final total = fields.length;
    return ProfileData(
      id: user['id'] ?? 0,
      name: user['name'] ?? '',
      email: user['email'],
      phone: user['phone'],
      avatar: profile['avatar'],
      fullName: profile['full_name'],
      gender: profile['gender'],
      birthDate: profile['birth_date'],
      address: profile['address'],
      city: profile['city'],
      province: profile['province'],
      postalCode: profile['postal_code'],
      completion: total > 0 ? filled / total : 0.0,
      filledCount: filled,
      totalCount: total,
    );
  }
}

class ProfileService {
  static Future<ProfileData> getProfile() async {
    final token = await TokenStorage.read();
    if (token == null) throw SessionExpiredException();

    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}${ApiConfig.profileEndpoint}'),
      headers: ApiConfig.headers(token: token),
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode == 401 || response.statusCode == 403) {
      await TokenStorage.clear();
      throw SessionExpiredException();
    }

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['success'] == true) {
        return ProfileData.fromJson(data['data']);
      }
    }
    throw Exception('Gagal mengambil profil');
  }

  static Future<ProfileData> updateProfile(Map<String, dynamic> changes) async {
    final token = await TokenStorage.read();
    if (token == null) throw SessionExpiredException();

    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}${ApiConfig.profileEndpoint}'),
      headers: ApiConfig.headers(token: token),
      body: jsonEncode(changes),
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode == 401 || response.statusCode == 403) {
      await TokenStorage.clear();
      throw SessionExpiredException();
    }

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['success'] == true) {
        return ProfileData.fromJson(data['data']);
      }
    }
    throw Exception('Gagal memperbarui profil');
  }
}