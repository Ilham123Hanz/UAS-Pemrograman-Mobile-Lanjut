// lib/services/api_service.dart
import 'dart:convert';
import 'dart:developer';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import '../models/cart.dart';
import '../models/user.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final String? responseBody;

  ApiException(this.statusCode, this.message, {this.responseBody});

  @override
  String toString() => 'ApiException($statusCode): $message';
}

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
    await prefs.setString(AppConstants.apiKeyKey, AppConstants.apiKey);
    log('ApiService initialized | token=${_token != null}', name: 'API');
  }

  Future<void> saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.tokenKey, token);
    log('Token saved', name: 'API');
  }

  Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.tokenKey);
    await prefs.remove(AppConstants.userKey);
    log('Token cleared', name: 'API');
  }

  Map<String, String> get _publicHeaders {
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'api-key': AppConstants.apiKey,
    };
  }

  Map<String, String> get _privateHeaders {
    final headers = Map<String, String>.from(_publicHeaders);
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Future<void> _logRequest(String method, String url, {Map<String, String>? headers, Object? body}) async {
    log('>>> $method $url', name: 'API');
    if (headers != null) {
      log('Headers: ${headers.keys.toList()}', name: 'API');
    }
    if (body != null) {
      log('Body: $body', name: 'API');
    }
  }

  void _logResponse(http.Response response) {
    log('<<< ${response.statusCode} ${response.request?.url}', name: 'API');
    log('Response: ${response.body}', name: 'API');
  }

  void _checkResponse(http.Response response, String operation) {
    _logResponse(response);
    if (response.statusCode == 401) {
      throw ApiException(401, 'Unauthorized: Token expired or invalid. Please login again.');
    } else if (response.statusCode == 404) {
      throw ApiException(404, 'Endpoint not found (404). Check API path.');
    } else if (response.statusCode == 422) {
      final error = jsonDecode(response.body);
      throw ApiException(422, 'Validation error: ${error['message'] ?? response.body}');
    } else if (response.statusCode >= 500) {
      throw ApiException(response.statusCode, 'Server error (${response.statusCode})');
    } else if (response.statusCode >= 400) {
      final error = jsonDecode(response.body);
      throw ApiException(response.statusCode, error['message'] ?? '$operation failed');
    }
  }

  // Authentication
  Future<User> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _logRequest('POST', '$baseUrl${AppConstants.registerEndpoint}', headers: _publicHeaders, body: {'name': name, 'email': email, 'phone': phone});
    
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

    _checkResponse(response, 'Registrasi');
    final data = jsonDecode(response.body);
    if (data['success'] == true) {
      final user = User.fromLoginResponse(data);
      if (user.token != null) await saveToken(user.token!);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.userKey, jsonEncode(user.toJson()));
      return user;
    } else {
      throw ApiException(response.statusCode, data['message'] ?? 'Registrasi gagal');
    }
  }

  Future<User> login(String email, String password) async {
    await _logRequest('POST', '$baseUrl${AppConstants.loginEndpoint}', headers: _publicHeaders, body: {'email': email});
    
    final response = await _client.post(
      Uri.parse('$baseUrl${AppConstants.loginEndpoint}'),
      headers: _publicHeaders,
      body: jsonEncode({'email': email, 'password': password}),
    );

    _checkResponse(response, 'Login');
    final data = jsonDecode(response.body);
    if (data['success'] == true) {
      final user = User.fromLoginResponse(data);
      await saveToken(user.token!);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.userKey, jsonEncode(user.toJson()));
      return user;
    } else {
      throw ApiException(response.statusCode, data['message'] ?? 'Login gagal');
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
    await _logRequest('GET', '$baseUrl${AppConstants.profileEndpoint}', headers: _privateHeaders);
    
    final response = await _client.get(
      Uri.parse('$baseUrl${AppConstants.profileEndpoint}'),
      headers: _privateHeaders,
    );

    _checkResponse(response, 'Get Profile');
    final data = jsonDecode(response.body);
    if (data['success'] == true) {
      return User.fromJson(data['data']['user']);
    } else {
      throw ApiException(response.statusCode, data['message'] ?? 'Gagal mengambil profil');
    }
  }

  Future<User> updateProfile(Map<String, dynamic> profileData) async {
    await _logRequest('PUT', '$baseUrl${AppConstants.profileEndpoint}', headers: _privateHeaders, body: profileData);
    
    final response = await _client.put(
      Uri.parse('$baseUrl${AppConstants.profileEndpoint}'),
      headers: _privateHeaders,
      body: jsonEncode(profileData),
    );

    _checkResponse(response, 'Update Profile');
    final data = jsonDecode(response.body);
    if (data['success'] == true) {
      return User.fromJson(data['data']['user']);
    } else {
      throw ApiException(response.statusCode, data['message'] ?? 'Gagal memperbarui profil');
    }
  }

  // Cart CRUD Operations
  Future<Cart> getCart() async {
    await _logRequest('GET', '$baseUrl${AppConstants.cartEndpoint}', headers: _privateHeaders);
    
    final response = await _client.get(
      Uri.parse('$baseUrl${AppConstants.cartEndpoint}'),
      headers: _privateHeaders,
    );

    _checkResponse(response, 'Get Cart');
    final data = jsonDecode(response.body);
    if (data['success'] == true) {
      // Handle different response structures
      final cartData = data['data'] ?? data;
      log('Cart data structure: ${cartData.keys.toList()}', name: 'API');
      return Cart.fromJson(cartData);
    } else {
      throw ApiException(response.statusCode, data['message'] ?? 'Gagal mengambil keranjang');
    }
  }

  Future<Cart> addToCart(int productId, int quantity) async {
    await _logRequest('POST', '$baseUrl${AppConstants.cartItemsEndpoint}', headers: _privateHeaders, body: {'product_id': productId, 'quantity': quantity});
    
    final response = await _client.post(
      Uri.parse('$baseUrl${AppConstants.cartItemsEndpoint}'),
      headers: _privateHeaders,
      body: jsonEncode({'product_id': productId, 'quantity': quantity}),
    );

    _checkResponse(response, 'Add to Cart');
    final data = jsonDecode(response.body);
    if (data['success'] == true) {
      final cartData = data['data'] ?? data;
      log('Add to cart response: ${cartData.keys.toList()}', name: 'API');
      return Cart.fromJson(cartData);
    } else {
      throw ApiException(response.statusCode, data['message'] ?? 'Gagal menambah ke keranjang');
    }
  }

  Future<Cart> updateCartItem(int itemId, int quantity) async {
    await _logRequest('PUT', '$baseUrl${AppConstants.cartItemsEndpoint}/$itemId', headers: _privateHeaders, body: {'quantity': quantity});
    
    final response = await _client.put(
      Uri.parse('$baseUrl${AppConstants.cartItemsEndpoint}/$itemId'),
      headers: _privateHeaders,
      body: jsonEncode({'quantity': quantity}),
    );

    _checkResponse(response, 'Update Cart Item');
    final data = jsonDecode(response.body);
    if (data['success'] == true) {
      final cartData = data['data'] ?? data;
      return Cart.fromJson(cartData);
    } else {
      throw ApiException(response.statusCode, data['message'] ?? 'Gagal memperbarui item');
    }
  }

  Future<bool> removeCartItem(int itemId) async {
    await _logRequest('DELETE', '$baseUrl${AppConstants.cartItemsEndpoint}/$itemId', headers: _privateHeaders);
    
    final response = await _client.delete(
      Uri.parse('$baseUrl${AppConstants.cartItemsEndpoint}/$itemId'),
      headers: _privateHeaders,
    );

    _checkResponse(response, 'Remove Cart Item');
    final data = jsonDecode(response.body);
    return data['success'] == true;
  }

  Future<bool> clearCart() async {
    await _logRequest('DELETE', '$baseUrl${AppConstants.cartEndpoint}', headers: _privateHeaders);
    
    final response = await _client.delete(
      Uri.parse('$baseUrl${AppConstants.cartEndpoint}'),
      headers: _privateHeaders,
    );

    _checkResponse(response, 'Clear Cart');
    final data = jsonDecode(response.body);
    return data['success'] == true;
  }

  // Products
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

    final uri = Uri.parse('$baseUrl${AppConstants.productsEndpoint}').replace(queryParameters: queryParams);
    await _logRequest('GET', uri.toString(), headers: _publicHeaders);
    
    final response = await _client.get(uri, headers: _publicHeaders);
    _checkResponse(response, 'Get Products');
    return jsonDecode(response.body);
  }

  Future<Map<String, dynamic>> getProductDetail(int id) async {
    await _logRequest('GET', '$baseUrl${AppConstants.productsEndpoint}/$id', headers: _publicHeaders);
    
    final response = await _client.get(
      Uri.parse('$baseUrl${AppConstants.productsEndpoint}/$id'),
      headers: _publicHeaders,
    );
    _checkResponse(response, 'Get Product Detail');
    return jsonDecode(response.body);
  }

  Future<Map<String, dynamic>> getCategories() async {
    await _logRequest('GET', '$baseUrl${AppConstants.categoriesEndpoint}', headers: _publicHeaders);
    
    final response = await _client.get(
      Uri.parse('$baseUrl${AppConstants.categoriesEndpoint}'),
      headers: _publicHeaders,
    );
    _checkResponse(response, 'Get Categories');
    return jsonDecode(response.body);
  }

  // History Operations
  Future<Map<String, dynamic>> getHistories({
    int page = 1,
    String? status,
  }) async {
    final queryParams = <String, String>{'page': page.toString()};
    if (status != null && status.isNotEmpty) queryParams['status'] = status;

    final uri = Uri.parse('$baseUrl/histories').replace(queryParameters: queryParams);
    await _logRequest('GET', uri.toString(), headers: _privateHeaders);
    
    final response = await _client.get(uri, headers: _privateHeaders);
    _checkResponse(response, 'Get Histories');
    return jsonDecode(response.body);
  }

  Future<Map<String, dynamic>> getHistoryDetail(int id) async {
    await _logRequest('GET', '$baseUrl/histories/$id', headers: _privateHeaders);
    
    final response = await _client.get(
      Uri.parse('$baseUrl/histories/$id'),
      headers: _privateHeaders,
    );
    _checkResponse(response, 'Get History Detail');
    return jsonDecode(response.body);
  }
}