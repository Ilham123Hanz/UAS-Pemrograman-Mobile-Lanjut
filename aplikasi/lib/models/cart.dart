// lib/models/cart.dart
typedef JsonMap = Map<String, dynamic>;

/// Base URL untuk gambar produk yang dikirim server sebagai path relatif.
const String _storageBase = 'https://mola.forloop.my.id/storage/';

int _toInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    return int.tryParse(value) ?? double.tryParse(value)?.toInt() ?? fallback;
  }
  return fallback;
}

double _toDouble(dynamic value, {double fallback = 0.0}) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) {
    return double.tryParse(value) ?? fallback;
  }
  return fallback;
}

bool _toBool(dynamic value, {bool fallback = true}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final lower = value.toLowerCase();
    if (lower == 'true' || lower == '1') return true;
    if (lower == 'false' || lower == '0') return false;
  }
  return fallback;
}

/// Mengubah path gambar dari server menjadi URL lengkap.
/// Kalau sudah berupa URL, nilainya dibiarkan apa adanya.
String? _resolveImage(String? value) {
  if (value == null) return null;
  final v = value.trim();
  if (v.isEmpty || v == 'null') return null;
  if (v.startsWith('http://') || v.startsWith('https://')) return v;

  final clean = v
      .replaceFirst(RegExp(r'^/'), '')
      .replaceFirst(RegExp(r'^storage/'), '');
  return '$_storageBase$clean';
}

/// Mencari gambar dari beberapa kemungkinan nama field di response API.
String? _readImage(JsonMap json) {
  for (final key in const ['image', 'image_url', 'image_path']) {
    final resolved = _resolveImage(json[key]?.toString());
    if (resolved != null) return resolved;
  }
  return null;
}

class CartItem {
  final int id;
  final int productId;
  final int quantity;
  final Product product;
  final double subtotal;

  CartItem({
    required this.id,
    required this.productId,
    required this.quantity,
    required this.product,
    required this.subtotal,
  });

  factory CartItem.fromJson(JsonMap json) {
    final rawProduct = json['product'];
    final JsonMap productMap = rawProduct is Map
        ? JsonMap.from(rawProduct)
        : {};
    final product = Product.fromJson(productMap);
    final quantity = _toInt(json['quantity']);
    final parsedSubtotal = _toDouble(json['subtotal']);
    final subtotal = parsedSubtotal > 0
        ? parsedSubtotal
        : product.price * quantity;

    return CartItem(
      id: _toInt(json['id']),
      productId: _toInt(json['product_id'], fallback: product.id),
      quantity: quantity,
      product: product,
      subtotal: subtotal,
    );
  }

  JsonMap toJson() {
    return {
      'id': id,
      'product_id': productId,
      'quantity': quantity,
      'product': product.toJson(),
      'subtotal': subtotal,
    };
  }
}

class Product {
  final int id;
  final String name;
  final String slug;
  final String sku;
  final String description;
  final double price;
  final int stock;
  final double weight;
  final bool isActive;
  final String? image;
  final Category? category;

  Product({
    required this.id,
    required this.name,
    required this.slug,
    required this.sku,
    required this.description,
    required this.price,
    required this.stock,
    required this.weight,
    required this.isActive,
    this.image,
    this.category,
  });

  factory Product.fromJson(JsonMap json) {
    final rawCategory = json['category'];
    return Product(
      id: _toInt(json['id']),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      sku: (json['sku'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      price: _toDouble(json['price']),
      stock: _toInt(json['stock']),
      weight: _toDouble(json['weight']),
      isActive: _toBool(json['is_active'], fallback: true),
      image: _readImage(json),
      category: rawCategory is Map
          ? Category.fromJson(JsonMap.from(rawCategory))
          : null,
    );
  }

  JsonMap toJson() {
    return {
      'id': id,
      'name': name,
      'slug': slug,
      'sku': sku,
      'description': description,
      'price': price,
      'stock': stock,
      'weight': weight,
      'is_active': isActive,
      'image': image,
      'category': category?.toJson(),
    };
  }
}

class Category {
  final int id;
  final String name;
  final String slug;
  final String? description;
  final String? image;
  final bool isActive;

  Category({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.image,
    required this.isActive,
  });

  factory Category.fromJson(JsonMap json) {
    return Category(
      id: _toInt(json['id']),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      description: json['description']?.toString(),
      image: _readImage(json),
      isActive: _toBool(json['is_active'], fallback: true),
    );
  }

  JsonMap toJson() {
    return {
      'id': id,
      'name': name,
      'slug': slug,
      'description': description,
      'image': image,
      'is_active': isActive,
    };
  }
}

class Cart {
  final List<CartItem> items;
  final int totalItems;
  final double totalPrice;

  Cart({
    required this.items,
    required this.totalItems,
    required this.totalPrice,
  });

  factory Cart.fromJson(JsonMap json) {
    // Handle nested data structure from API
    final rawData = json['data'];
    final JsonMap data = rawData is Map ? JsonMap.from(rawData) : json;
    final rawItems = data['items'];
    final itemsList = rawItems is List ? rawItems : const [];

    final List<CartItem> items = [];
    for (final item in itemsList) {
      if (item is Map) {
        items.add(CartItem.fromJson(JsonMap.from(item)));
      }
    }

    final computedItems = items.fold<int>(0, (sum, i) => sum + i.quantity);
    final computedPrice = items.fold<double>(
      0.0,
      (sum, i) =>
          sum + (i.subtotal > 0 ? i.subtotal : i.product.price * i.quantity),
    );

    final parsedItems = _toInt(data['total_items'], fallback: computedItems);
    final parsedPrice = _toDouble(data['total_price'], fallback: computedPrice);

    return Cart(
      items: items,
      totalItems: items.isNotEmpty && parsedItems <= 0
          ? computedItems
          : parsedItems,
      totalPrice: items.isNotEmpty && parsedPrice <= 0
          ? computedPrice
          : parsedPrice,
    );
  }

  JsonMap toJson() {
    return {
      'items': items.map((i) => i.toJson()).toList(),
      'total_items': totalItems,
      'total_price': totalPrice,
    };
  }
}

class CartListResponse {
  final List<Cart> carts;
  final int total;
  final int skip;
  final int limit;

  CartListResponse({
    required this.carts,
    required this.total,
    required this.skip,
    required this.limit,
  });

  factory CartListResponse.fromJson(JsonMap json) {
    final rawCartData = json['data'];
    final JsonMap cartData = rawCartData is Map
        ? JsonMap.from(rawCartData)
        : json;
    final cart = Cart.fromJson(cartData);

    return CartListResponse(carts: [cart], total: 1, skip: 0, limit: 1);
  }
}
