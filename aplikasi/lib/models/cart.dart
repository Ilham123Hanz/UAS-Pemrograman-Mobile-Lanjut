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

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: json['id'] ?? 0,
      productId: json['product_id'] ?? 0,
      quantity: json['quantity'] ?? 0,
      product: Product.fromJson(json['product'] ?? {}),
      subtotal: (json['subtotal'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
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

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      sku: json['sku'] ?? '',
      description: json['description'] ?? '',
      price: (json['price'] ?? 0).toDouble(),
      stock: json['stock'] ?? 0,
      weight: (json['weight'] ?? 0).toDouble(),
      isActive: json['is_active'] ?? true,
      image: json['image'],
      category: json['category'] != null ? Category.fromJson(json['category']) : null,
    );
  }

  Map<String, dynamic> toJson() {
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

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      slug: json['slug'] ?? '',
      description: json['description'],
      image: json['image'],
      isActive: json['is_active'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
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

  factory Cart.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? json;
    var itemsList = data['items'] as List? ?? [];
    List<CartItem> items = itemsList.map((i) => CartItem.fromJson(i)).toList();

    return Cart(
      items: items,
      totalItems: data['total_items'] ?? items.fold(0, (sum, item) => sum + item.quantity),
      totalPrice: (data['total_price'] ?? items.fold(0.0, (sum, item) => sum + item.subtotal)).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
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

  factory CartListResponse.fromJson(Map<String, dynamic> json) {
    // Mola API returns single cart, not list
    var cartData = json['data'] ?? json;
    Cart cart = Cart.fromJson(cartData);
    
    return CartListResponse(
      carts: [cart],
      total: 1,
      skip: 0,
      limit: 1,
    );
  }
}