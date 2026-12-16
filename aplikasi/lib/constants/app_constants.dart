class AppConstants {
  static const String baseUrl = 'https://mola.forloop.my.id/api';
  static const String apiKey = 'moL@-2026';
  
  // Auth endpoints
  static const String registerEndpoint = '/register';
  static const String loginEndpoint = '/login';
  static const String logoutEndpoint = '/logout';
  static const String profileEndpoint = '/profile';
  static const String avatarEndpoint = '/profile/avatar';
  
  // Cart endpoints
  static const String cartEndpoint = '/cart';
  static const String cartItemsEndpoint = '/cart/items';
  
  // Product endpoints (for reference)
  static const String productsEndpoint = '/products';
  static const String categoriesEndpoint = '/categories';
  
  // Storage keys
  static const String tokenKey = 'access_token';
  static const String userKey = 'user_data';
  static const String apiKeyKey = 'api_key';
  
  // Colors
  static const int primaryColorValue = 0xFF5B5CFF; // Mola purple
  static const int secondaryColorValue = 0xFF4445E8;
  static const int backgroundColorValue = 0xFFF5F5F5;
  static const int cardColorValue = 0xFFFFFFFF;
  static const int textPrimaryValue = 0xFF171923;
  static const int textSecondaryValue = 0xFF687386;
  static const int successColorValue = 0xFF16803D;
  static const int warningColorValue = 0xFFB66B00;
  static const int errorColorValue = 0xFFDC2626;
}