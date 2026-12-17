import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import '../models/user.dart';
import '../models/cart.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final http.Client _client = http.Client();
  String? _token;

  String get baseUrl => AppConstants.baseUrl;
  String? get token => _token;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(AppConstants.tokenKey);
    // Save API key
    await prefs.setString(AppConstants.apiKeyKey, AppConstants.apiKey);
  }

  Future<void> saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.tokenKey, token);
  }

  Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.tokenKey);
    await prefs.remove(AppConstants.userKey);
  }

  Map<String, String> get _publicHeaders {
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'api-key': AppConstants.apiKey,
    };
  }

  Map<String, String> get _privateHeaders {
    final headers = _publicHeaders;
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  // Authentication
  Future<User> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await _client.post(
      Uri.parse('$baseUrl${AppConstants.registerEndpoint}'),
      headers: _publicHeaders,
      body: jsonEncode({
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
        'password_confirmation': passwordConfirmation,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        final user = User.fromLoginResponse(data);
        if (user.token != null) {
          await saveToken(user.token!);
        }
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppConstants.userKey, jsonEncode(user.toJson()));
        return user;
      } else {
        throw Exception(data['message'] ?? 'Registrasi gagal');
      }
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Registrasi gagal');
    }
  }

  Future<User> login(String email, String password) async {
    final response = await _client.post(
      Uri.parse('$baseUrl${AppConstants.loginEndpoint}'),
      headers: _publicHeaders,
      body: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        final user = User.fromLoginResponse(data);
        await saveToken(user.token!);

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppConstants.userKey, jsonEncode(user.toJson()));

        return user;
      } else {
        throw Exception(data['message'] ?? 'Login gagal');
      }
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Login gagal');
    }
  }

  Future<void> logout() async {
    if (_token != null) {
      await _client.post(
        Uri.parse('$baseUrl${AppConstants.logoutEndpoint}'),
        headers: _privateHeaders,
      );
    }
    await clearToken();
  }

  Future<User> getProfile() async {
    final response = await _client.get(
      Uri.parse('$baseUrl${AppConstants.profileEndpoint}'),
      headers: _privateHeaders,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        return User.fromJson(data['data']['user']);
      } else {
        throw Exception(data['message'] ?? 'Gagal mengambil profil');
      }
    } else {
      throw Exception('Gagal mengambil profil');
    }
  }

  Future<User> updateProfile(Map<String, dynamic> profileData) async {
    final response = await _client.put(
      Uri.parse('$baseUrl${AppConstants.profileEndpoint}'),
      headers: _privateHeaders,
      body: jsonEncode(profileData),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        return User.fromJson(data['data']['user']);
      } else {
        throw Exception(data['message'] ?? 'Gagal memperbarui profil');
      }
    } else {
      throw Exception('Gagal memperbarui profil');
    }
  }

  // Cart CRUD Operations
  Future<Cart> getCart() async {
    final response = await _client.get(
      Uri.parse('$baseUrl${AppConstants.cartEndpoint}'),
      headers: _privateHeaders,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        return Cart.fromJson(data['data']);
      } else {
        throw Exception(data['message'] ?? 'Gagal mengambil keranjang');
      }
    } else {
      throw Exception('Gagal mengambil keranjang');
    }
  }

  Future<Cart> addToCart(int productId, int quantity) async {
    final response = await _client.post(
      Uri.parse('$baseUrl${AppConstants.cartItemsEndpoint}'),
      headers: _privateHeaders,
      body: jsonEncode({'product_id': productId, 'quantity': quantity}),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        return Cart.fromJson(data['data']);
      } else {
        throw Exception(data['message'] ?? 'Gagal menambah ke keranjang');
      }
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Gagal menambah ke keranjang');
    }
  }

  Future<Cart> updateCartItem(int itemId, int quantity) async {
    final response = await _client.put(
      Uri.parse('$baseUrl${AppConstants.cartItemsEndpoint}/$itemId'),
      headers: _privateHeaders,
      body: jsonEncode({'quantity': quantity}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        return Cart.fromJson(data['data']);
      } else {
        throw Exception(data['message'] ?? 'Gagal memperbarui item');
      }
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Gagal memperbarui item');
    }
  }

  Future<bool> removeCartItem(int itemId) async {
    final response = await _client.delete(
      Uri.parse('$baseUrl${AppConstants.cartItemsEndpoint}/$itemId'),
      headers: _privateHeaders,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['success'] == true;
    } else {
      throw Exception('Gagal menghapus item');
    }
  }

  Future<bool> clearCart() async {
    final response = await _client.delete(
      Uri.parse('$baseUrl${AppConstants.cartEndpoint}'),
      headers: _privateHeaders,
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['success'] == true;
    } else {
      throw Exception('Gagal mengosongkan keranjang');
    }
  }

  // Products (for browsing to add to cart)
  Future<Map<String, dynamic>> getProducts({
    int page = 1,
    String? search,
    int? categoryId,
    double? minPrice,
    double? maxPrice,
  }) async {
    final queryParams = <String, String>{'page': page.toString()};
    if (search != null && search.isNotEmpty) queryParams['search'] = search;
    if (categoryId != null) queryParams['category_id'] = categoryId.toString();
    if (minPrice != null) queryParams['min_price'] = minPrice.toString();
    if (maxPrice != null) queryParams['max_price'] = maxPrice.toString();

    final uri = Uri.parse('$baseUrl${AppConstants.productsEndpoint}')
        .replace(queryParameters: queryParams);
    final response = await _client.get(uri, headers: _publicHeaders);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Gagal mengambil produk');
    }
  }

  Future<Map<String, dynamic>> getProductDetail(int id) async {
    final response = await _client.get(
      Uri.parse('$baseUrl${AppConstants.productsEndpoint}/$id'),
      headers: _publicHeaders,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Gagal mengambil detail produk');
    }
  }

  Future<Map<String, dynamic>> getCategories() async {
    final response = await _client.get(
      Uri.parse('$baseUrl${AppConstants.categoriesEndpoint}'),
      headers: _publicHeaders,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Gagal mengambil kategori');
    }
  }

  // History Operations
  Future<Map<String, dynamic>> getHistories({
    int page = 1,
    String? status,
  }) async {
    final queryParams = <String, String>{'page': page.toString()};
    if (status != null && status.isNotEmpty) {
      queryParams['status'] = status;
    }

    final uri = Uri.parse('$baseUrl/histories')
        .replace(queryParameters: queryParams);
    final response = await _client.get(uri, headers: _privateHeaders);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Gagal mengambil riwayat pesanan');
    }
  }

  Future<Map<String, dynamic>> getHistoryDetail(int id) async {
    final response = await _client.get(
      Uri.parse('$baseUrl/histories/$id'),
      headers: _privateHeaders,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Gagal mengambil detail riwayat pesanan');
    }
  }
}
