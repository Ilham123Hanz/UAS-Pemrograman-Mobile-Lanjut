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
  
  // Colors - Using blue theme (brandBlue from app_colors.dart)
  static const int primaryColorValue = 0xFF1E88E5;    // brandBlue
  static const int secondaryColorValue = 0xFF1565C0;  // brandBlueDark
  static const int backgroundColorValue = 0xFFF5F5F5; // scaffoldBg
  static const int cardColorValue = 0xFFFFFFFF;       // cardWhite
  static const int textPrimaryValue = 0xFF1D1D1F;     // textPrimary
  static const int textSecondaryValue = 0xFF6E6E73;   // textSecondary
  static const int successColorValue = 0xFF34C759;    // brandGreen
  static const int warningColorValue = 0xFFFF9F0A;    // brandOrange
  static const int errorColorValue = 0xFFFF3B30;      // brandRed
}