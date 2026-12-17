// lib/services/product_service.dart
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../constants/app_constants.dart';
import '../models/cart.dart';
import 'api_service.dart';

/// Data form produk (tambah & edit). Dikirim sebagai multipart/form-data.
class ProductInput {
  final int? categoryId;
  final String name;
  final String? slug;
  final String sku;
  final String? description;
  final double price;
  final int stock;
  final double? weight;
  final bool isActive;
  final Uint8List? imageBytes;
  final String? imageName;

  const ProductInput({
    required this.categoryId,
    required this.name,
    required this.slug,
    required this.sku,
    required this.description,
    required this.price,
    required this.stock,
    required this.weight,
    required this.isActive,
    this.imageBytes,
    this.imageName,
  });

  Map<String, String> toFields() {
    final fields = <String, String>{
      'name': name,
      'sku': sku,
      'price': price.toString(),
      'stock': stock.toString(),
      'is_active': isActive ? '1' : '0',
      // String kosong dikonversi backend menjadi null (nullable field)
      'category_id': categoryId?.toString() ?? '',
      'description': description ?? '',
      'weight': weight?.toString() ?? '',
    };
    // Slug hanya dikirim kalau diisi, supaya backend membuatnya otomatis dari name
    if (slug != null && slug!.isNotEmpty) fields['slug'] = slug!;
    return fields;
  }
}

class ProductService {
  ProductService._();
  static final ProductService instance = ProductService._();

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse('${AppConstants.baseUrl}$path');
    return query == null ? base : base.replace(queryParameters: query);
  }

  Map<String, String> _headers({bool withToken = true}) {
    final headers = <String, String>{
      'Accept': 'application/json',
      'api-key': AppConstants.apiKey,
    };
    final token = ApiService().token;
    if (withToken && token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  /// Membaca response, lalu melempar ApiException kalau gagal.
  /// Error validasi (422) digabung dari field `errors` supaya jelas.
  JsonMap _decode(http.Response res) {
    JsonMap body = {};
    try {
      final parsed = jsonDecode(res.body);
      if (parsed is Map) body = JsonMap.from(parsed);
    } catch (_) {
      // body bukan JSON, biarkan body kosong
    }

    final status = res.statusCode;
    if (status == 401) {
      throw ApiException(401, 'Sesi habis. Silakan login ulang.');
    }
    if (status == 422 && body['errors'] is Map) {
      final messages = (body['errors'] as Map).values
          .expand((v) => v is List ? v : [v])
          .map((e) => e.toString());
      throw ApiException(422, messages.join('\n'));
    }
    if (status >= 400) {
      throw ApiException(
        status,
        body['message']?.toString() ?? 'Permintaan gagal ($status)',
      );
    }
    if (body['success'] != true) {
      throw ApiException(
        status,
        body['message']?.toString() ?? 'Permintaan gagal',
      );
    }
    return body;
  }

  int? _lastPage(JsonMap body) {
    final meta = body['pagination'] ?? body['meta'];
    if (meta is Map && meta['last_page'] != null) {
      return int.tryParse(meta['last_page'].toString());
    }
    return null;
  }

  /// Mengambil semua produk aktif dari GET /products (mengikuti halaman).
  Future<List<Product>> fetchAllProducts({String? search}) async {
    final products = <Product>[];
    var page = 1;

    while (true) {
      final query = <String, String>{'page': '$page'};
      final keyword = search?.trim() ?? '';
      if (keyword.isNotEmpty) query['search'] = keyword;

      final res = await http.get(
        _uri(AppConstants.productsEndpoint, query),
        headers: _headers(withToken: false),
      );
      final body = _decode(res);

      final list = body['data'];
      if (list is! List || list.isEmpty) break;
      products.addAll(
        list.whereType<Map>().map((m) => Product.fromJson(JsonMap.from(m))),
      );

      final last = _lastPage(body);
      if (last == null || page >= last || page >= 50) break;
      page++;
    }
    return products;
  }

  Future<List<Category>> fetchCategories() async {
    final res = await http.get(
      _uri(AppConstants.categoriesEndpoint),
      headers: _headers(withToken: false),
    );
    final body = _decode(res);
    final list = body['data'];
    if (list is! List) return [];
    return list
        .whereType<Map>()
        .map((m) => Category.fromJson(JsonMap.from(m)))
        .toList();
  }

  Future<Product> createProduct(ProductInput input) {
    final req = http.MultipartRequest(
      'POST',
      _uri(AppConstants.productsEndpoint),
    );
    return _submit(req, input);
  }

  Future<Product> updateProduct(int id, ProductInput input) {
    final req = http.MultipartRequest(
      'POST',
      _uri('${AppConstants.productsEndpoint}/$id'),
    );
    // Laravel tidak membaca body multipart pada method PUT,
    // jadi dikirim sebagai POST dengan _method=PUT.
    req.fields['_method'] = 'PUT';
    return _submit(req, input);
  }

  Future<void> deleteProduct(int id) async {
    final res = await http.delete(
      _uri('${AppConstants.productsEndpoint}/$id'),
      headers: _headers(),
    );
    _decode(res);
  }

  Future<Product> _submit(http.MultipartRequest req, ProductInput input) async {
    req.headers.addAll(_headers());
    req.fields.addAll(input.toFields());

    final bytes = input.imageBytes;
    if (bytes != null) {
      req.files.add(
        http.MultipartFile.fromBytes(
          'image',
          bytes,
          filename: input.imageName ?? 'product.jpg',
        ),
      );
    }

    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);
    final body = _decode(res);

    final data = body['data'];
    if (data is! Map) {
      throw ApiException(res.statusCode, 'Format response produk tidak sesuai.');
    }
    return Product.fromJson(JsonMap.from(data));
  }
}

/// Format angka ke rupiah, contoh 5499000 -> 5.499.000
String formatRupiah(double amount) {
  return amount.toStringAsFixed(0).replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (Match m) => '${m[1]}.',
  );
}

/// Pesan error yang ramah untuk ditampilkan ke pengguna.
String errorMessage(Object e) {
  if (e is ApiException) return e.message;
  return e.toString().replaceFirst('Exception: ', '');
}
