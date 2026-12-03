class ApiConfig {
  // TODO: sesuaikan dengan base URL di dokumentasi dosen (cek bagian "Introduction")
  static const String baseUrl = 'https://mola.forloop.my.id/api';
  static const String apiKey = 'moL@-2026';

  static Map<String, String> headers({String? token}) => {
        'Accept': 'application/json',
        'api-key': apiKey,
        if (token != null) 'Authorization': 'Bearer $token',
      };
}
