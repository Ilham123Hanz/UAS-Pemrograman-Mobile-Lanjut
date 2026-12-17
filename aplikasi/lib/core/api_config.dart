// lib/core/api_config.dart
class ApiConfig {
  static const String baseUrl = 'https://mola.forloop.my.id/api';
  static const String apiKey = 'moL@-2026';

  static Map<String, String> headers({String? token}) {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'api-key': apiKey,
    };
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // Auth endpoints
  static const String loginEndpoint = '/login';
  static const String registerEndpoint = '/register';
  static const String logoutEndpoint = '/logout';
  static const String profileEndpoint = '/profile';
  static const String avatarEndpoint = '/profile/avatar';

  // Cart endpoints
  static const String cartEndpoint = '/cart';
  static const String cartItemsEndpoint = '/cart/items';

  // Product endpoints
  static const String productsEndpoint = '/products';
  static const String categoriesEndpoint = '/categories';

  // History endpoints
  static const String historiesEndpoint = '/histories';
}
