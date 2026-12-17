// lib/screens/belanja/belanja_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/cart_viewmodel.dart';
import '../../services/api_service.dart';
import '../cart/cart_list_screen.dart';

typedef ProductMap = Map<String, dynamic>;

class BelanjaScreen extends StatefulWidget {
  const BelanjaScreen({super.key});

  @override
  State<BelanjaScreen> createState() => _BelanjaScreenState();
}

class _BelanjaScreenState extends State<BelanjaScreen>
    with SingleTickerProviderStateMixin {
  static const Color _alfaRed = Color(0xFFD00B1C);
  static const Color _alfaBlue = Color(0xFF1565C0);
  static const Color _bgGrey = Color(0xFFF5F5F5);
  static const Color _textDark = Color(0xFF212121);
  static const Color _textMuted = Color(0xFF757575);

  static const List<ProductMap> _categories = [
    {
      'icon': Icons.face_retouching_natural,
      'label': 'Kecantikan',
      'color': Colors.pink,
    },
    {
      'icon': Icons.local_grocery_store,
      'label': 'Makanan & Minuman',
      'color': Colors.orange,
    },
    {'icon': Icons.phone_android, 'label': 'Elektronik', 'color': Colors.blue},
    {
      'icon': Icons.home_outlined,
      'label': 'Rumah Tangga',
      'color': Colors.green,
    },
    {'icon': Icons.checkroom, 'label': 'Fashion', 'color': Colors.purple},
    {'icon': Icons.sports_esports, 'label': 'Olahraga', 'color': Colors.red},
    {'icon': Icons.toys, 'label': 'Mainan', 'color': Colors.teal},
    {
      'icon': Icons.medical_services,
      'label': 'Kesehatan',
      'color': Colors.indigo,
    },
  ];

  late TabController _tabController;
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  List<ProductMap> _products = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;
  int _currentPage = 1;
  int _requestId = 0;
  String? _searchQuery;
  int? _selectedCategoryId;
  int? _addingProductId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _apiService.initialize().then((_) {
      if (!mounted) return;
      _loadProducts(refresh: true);
      Provider.of<CartViewModel>(context, listen: false).loadCart();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  List<ProductMap> _extractProducts(ProductMap response) {
    final rawData = response['data'];
    List<dynamic> list = [];
    if (rawData is List) {
      list = rawData;
    } else if (rawData is Map) {
      if (rawData['data'] is List) {
        list = rawData['data'] as List<dynamic>;
      } else if (rawData['products'] is List) {
        list = rawData['products'] as List<dynamic>;
      }
    }

    final result = <ProductMap>[];
    for (final item in list) {
      if (item is Map) {
        result.add(ProductMap.from(item));
      }
    }
    return result;
  }

  String? _extractNextPageUrl(ProductMap response) {
    if (response['next_page_url'] != null) {
      return response['next_page_url'].toString();
    }
    final rawData = response['data'];
    if (rawData is Map && rawData['next_page_url'] != null) {
      return rawData['next_page_url'].toString();
    }
    return null;
  }

  String _resolveImageUrl(dynamic rawUrl) {
    final url = rawUrl?.toString() ?? '';
    if (url.isEmpty) return '';
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    final cleanPath = url.replaceFirst(RegExp(r'^/'), '');
    return 'https://mola.forloop.my.id/storage/$cleanPath';
  }

  Future<void> _loadProducts({bool refresh = false}) async {
    if (_isLoading && !refresh) return;

    final currentRequestId = ++_requestId;
    if (refresh) {
      _currentPage = 1;
      _hasMore = true;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await _apiService.getProducts(
        page: _currentPage,
        search: _searchQuery,
        categoryId: _selectedCategoryId,
      );
      if (!mounted || currentRequestId != _requestId) return;

      final parsed = _extractProducts(data);
      setState(() {
        if (refresh) {
          _products = parsed;
          _currentPage = 2;
        } else {
          _products = [..._products, ...parsed];
          _currentPage++;
        }
        _hasMore = _extractNextPageUrl(data) != null;
      });
    } catch (e) {
      if (!mounted || currentRequestId != _requestId) return;
      final message = e.toString().replaceFirst('Exception: ', '');
      setState(() => _errorMessage = message);
    } finally {
      if (mounted && currentRequestId == _requestId) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadMoreProducts() async {
    if (_isLoadingMore || !_hasMore || _isLoading) return;

    setState(() => _isLoadingMore = true);
    try {
      final data = await _apiService.getProducts(
        page: _currentPage,
        search: _searchQuery,
        categoryId: _selectedCategoryId,
      );
      if (!mounted) return;

      final parsed = _extractProducts(data);
      setState(() {
        _products = [..._products, ...parsed];
        _hasMore = _extractNextPageUrl(data) != null;
        _currentPage++;
      });
    } catch (_) {
      // Abaikan error load-more agar daftar produk yang sudah tampil tetap aman
    } finally {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  List<ProductMap> _getFilteredProducts(String? filter) {
    if (filter == null) return _products;

    if (filter == 'new') {
      final matched = _products.where((p) {
        final badges = (p['badges'] is List ? p['badges'] as List : const [])
            .map((b) => b.toString().toLowerCase())
            .toList();
        return badges.any((b) => b.contains('new') || b.contains('baru'));
      }).toList();
      if (matched.isNotEmpty) return matched;

      final sorted = List<ProductMap>.from(_products);
      sorted.sort((a, b) {
        final idA = int.tryParse((a['id'] ?? 0).toString()) ?? 0;
        final idB = int.tryParse((b['id'] ?? 0).toString()) ?? 0;
        return idB.compareTo(idA);
      });
      return sorted;
    }

    if (filter == 'hot') {
      final matched = _products.where((p) {
        final price = double.tryParse((p['price'] ?? 0).toString()) ?? 0.0;
        final originalPrice = p['original_price'] != null
            ? double.tryParse(p['original_price'].toString())
            : null;
        final hasDiscount = originalPrice != null && originalPrice > price;
        final badges = (p['badges'] is List ? p['badges'] as List : const [])
            .map((b) => b.toString().toLowerCase())
            .toList();
        final hasBadge = badges.any(
          (b) =>
              b.contains('hot') ||
              b.contains('sale') ||
              b.contains('diskon') ||
              b.contains('populer'),
        );
        return hasDiscount || hasBadge;
      }).toList();
      if (matched.isNotEmpty) return matched;

      final sorted = List<ProductMap>.from(_products);
      sorted.sort((a, b) {
        final soldA = int.tryParse((a['sold_count'] ?? 0).toString()) ?? 0;
        final soldB = int.tryParse((b['sold_count'] ?? 0).toString()) ?? 0;
        return soldB.compareTo(soldA);
      });
      return sorted;
    }

    if (filter == 'brand') {
      final matched = _products.where((p) {
        final rating = double.tryParse((p['rating'] ?? 0).toString()) ?? 0.0;
        final badges = (p['badges'] is List ? p['badges'] as List : const [])
            .map((b) => b.toString().toLowerCase())
            .toList();
        final hasBadge = badges.any(
          (b) =>
              b.contains('best') ||
              b.contains('terlaris') ||
              b.contains('brand'),
        );
        return hasBadge || rating >= 4.0;
      }).toList();
      if (matched.isNotEmpty) return matched;

      final sorted = List<ProductMap>.from(_products);
      sorted.sort((a, b) {
        final ratingA = double.tryParse((a['rating'] ?? 0).toString()) ?? 0.0;
        final ratingB = double.tryParse((b['rating'] ?? 0).toString()) ?? 0.0;
        return ratingB.compareTo(ratingA);
      });
      return sorted;
    }

    return _products;
  }

  String _formatCurrency(double amount) {
    return amount
        .toStringAsFixed(0)
        .replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    setState(() {});
    _searchDebounce = Timer(const Duration(milliseconds: 450), () {
      _searchQuery = value.trim().isEmpty ? null : value.trim();
      _loadProducts(refresh: true);
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _searchQuery = null);
    _loadProducts(refresh: true);
  }

  void _clearCategoryFilter() {
    setState(() => _selectedCategoryId = null);
    _loadProducts(refresh: true);
  }

  Future<void> _addToCart(int productId, CartViewModel cartVM) async {
    if (_addingProductId != null) return;

    if (productId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ID produk tidak valid (0). Cek data dari API produk.'),
          backgroundColor: _alfaRed,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() => _addingProductId = productId);
    try {
      debugPrint('Klik + Keranjang | productId=$productId');
      final success = await cartVM.addToCart(productId, 1);
      debugPrint(
        'Hasil + Keranjang | success=$success | totalItems=${cartVM.totalItems} | error=${cartVM.errorMessage}',
      );
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Produk ditambahkan ke keranjang'
                : (cartVM.errorMessage ?? 'Gagal menambah ke keranjang'),
          ),
          backgroundColor: success ? const Color(0xFF2E7D32) : _alfaRed,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      debugPrint('Error + Keranjang | $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: _alfaRed,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _addingProductId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgGrey,
      appBar: AppBar(
        title: const Text(
          'Belanja',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: _alfaRed,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          Consumer<CartViewModel>(
            builder: (context, cartVM, _) {
              final count = cartVM.totalItems;
              return IconButton(
                tooltip: 'Keranjang Belanja',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CartListScreen()),
                  );
                },
                icon: Badge(
                  isLabelVisible: count > 0,
                  backgroundColor: Colors.white,
                  textColor: _alfaRed,
                  label: Text(
                    count > 99 ? '99+' : '$count',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
              );
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              indicatorColor: _alfaBlue,
              indicatorWeight: 3,
              labelColor: _alfaBlue,
              unselectedLabelColor: const Color(0xFF616161),
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 12.5,
              ),
              isScrollable: true,
              tabs: const [
                Tab(text: 'Untukmu'),
                Tab(text: 'Produk Online'),
                Tab(text: 'New Arrival'),
                Tab(text: 'Hot Deals'),
                Tab(text: 'Brand Pilihan'),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildUntukmuTab(),
          _buildProductListTab(),
          _buildProductListTab(filter: 'new'),
          _buildProductListTab(filter: 'hot'),
          _buildProductListTab(filter: 'brand'),
        ],
      ),
    );
  }

  Widget _buildUntukmuTab() {
    return RefreshIndicator(
      color: _alfaRed,
      onRefresh: () => _loadProducts(refresh: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Cari produk...',
                  prefixIcon: Icon(Icons.search, color: Colors.grey.shade500),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          onPressed: _clearSearch,
                          icon: const Icon(Icons.close, size: 18),
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onChanged: _onSearchChanged,
              ),
            ),
            if (_selectedCategoryId != null) ...[
              const SizedBox(height: 10),
              _buildActiveCategoryChip(),
            ],
            const SizedBox(height: 16),
            _buildBannerCarousel(),
            const SizedBox(height: 20),
            _buildSectionTitle('Belanja Berdasarkan Kategori'),
            const SizedBox(height: 12),
            _buildCategoryGrid(),
            const SizedBox(height: 20),
            _buildSectionTitle('Rekomendasi Untuk Kamu'),
            const SizedBox(height: 12),
            _buildRecommendedGrid(),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveCategoryChip() {
    final index = (_selectedCategoryId ?? 1) - 1;
    final label = (index >= 0 && index < _categories.length)
        ? _categories[index]['label'].toString()
        : 'Kategori #$_selectedCategoryId';

    return InputChip(
      label: Text(
        'Kategori: $label',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: _alfaBlue,
        ),
      ),
      backgroundColor: _alfaBlue.withValues(alpha: 0.08),
      side: const BorderSide(color: _alfaBlue),
      deleteIconColor: _alfaBlue,
      onDeleted: _clearCategoryFilter,
    );
  }

  Widget _buildBannerCarousel() {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 150),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [_alfaRed, Color(0xFF8E0000)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: _alfaRed.withValues(alpha: 0.28),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -40,
            right: -40,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.1),
              ),
            ),
          ),
          Positioned(
            bottom: -30,
            left: -30,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'PALING MURAH SEJAGAT',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'DOUBLE A Poin',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Penyelamat Tanggal Tua',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _buildBannerChip('VOUCHER'),
                    _buildBannerChip('BEBAS ONGKIR'),
                    _buildBannerChip('A-POIN'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildCategoryGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        mainAxisExtent: 98,
      ),
      itemCount: _categories.length,
      itemBuilder: (context, index) {
        final cat = _categories[index];
        final categoryId = index + 1;
        final isSelected = _selectedCategoryId == categoryId;
        final color = cat['color'] as Color;

        return InkWell(
          onTap: () {
            setState(() => _selectedCategoryId = categoryId);
            _loadProducts(refresh: true);
            _tabController.animateTo(1);
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? _alfaBlue : Colors.transparent,
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(cat['icon'] as IconData, color: color, size: 22),
                ),
                const SizedBox(height: 6),
                Text(
                  cat['label'] as String,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: _textDark,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProductListTab({String? filter}) {
    return RefreshIndicator(
      color: _alfaRed,
      onRefresh: () => _loadProducts(refresh: true),
      child: _buildProductListView(filter: filter),
    );
  }

  Widget _buildProductListView({String? filter}) {
    if (_isLoading && _products.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: _alfaRed));
    }

    if (_errorMessage != null && _products.isEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _textMuted),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => _loadProducts(refresh: true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _alfaRed,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final products = _getFilteredProducts(filter);

    if (products.isEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Belum ada produk',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: _textDark,
                    ),
                  ),
                  if (_selectedCategoryId != null) ...[
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _clearCategoryFilter,
                      child: const Text('Hapus Filter Kategori'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        if (_selectedCategoryId != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _buildActiveCategoryChip(),
            ),
          ),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification.metrics.axis == Axis.vertical &&
                  notification.metrics.pixels >=
                      notification.metrics.maxScrollExtent - 200) {
                _loadMoreProducts();
              }
              return false;
            },
            child: GridView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 210,
                mainAxisExtent: 320,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: products.length + (_isLoadingMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= products.length) {
                  return const Center(
                    child: CircularProgressIndicator(color: _alfaRed),
                  );
                }
                return _buildProductCard(products[index]);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecommendedGrid() {
    if (_isLoading && _products.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator(color: _alfaRed)),
      );
    }

    if (_errorMessage != null && _products.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            const Icon(Icons.cloud_off, size: 36, color: Colors.grey),
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: _textMuted),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => _loadProducts(refresh: true),
              style: ElevatedButton.styleFrom(
                backgroundColor: _alfaRed,
                foregroundColor: Colors.white,
              ),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (_products.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Text(
            'Belum ada produk yang cocok',
            style: TextStyle(color: _textMuted, fontSize: 13),
          ),
        ),
      );
    }

    final displayCount = _products.length > 4 ? 4 : _products.length;

    return Column(
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 210,
            mainAxisExtent: 320,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: displayCount,
          itemBuilder: (context, index) => _buildProductCard(_products[index]),
        ),
        if (_products.length > 4) ...[
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => _tabController.animateTo(1),
              child: Text(
                'Lihat Semua (${_products.length} produk)',
                style: const TextStyle(
                  color: _alfaBlue,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildProductCard(ProductMap product) {
    final imageUrl = _resolveImageUrl(product['image_url'] ?? product['image']);
    final name = (product['name'] ?? 'Produk').toString();
    final price = double.tryParse((product['price'] ?? 0).toString()) ?? 0.0;
    final originalPrice = product['original_price'] != null
        ? double.tryParse(product['original_price'].toString())
        : null;
    final rating = double.tryParse((product['rating'] ?? 0).toString()) ?? 0.0;
    final soldCount =
        int.tryParse((product['sold_count'] ?? 0).toString()) ?? 0;
    final badges = product['badges'] is List
        ? product['badges'] as List
        : const [];
    final productId = int.tryParse((product['id'] ?? 0).toString()) ?? 0;
    final isAdding = _addingProductId == productId;

    return Consumer<CartViewModel>(
      builder: (context, cartVM, child) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(12),
                      ),
                      child: imageUrl.isNotEmpty
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: Colors.grey.shade100,
                                child: Icon(
                                  Icons.image_outlined,
                                  color: Colors.grey.shade400,
                                  size: 36,
                                ),
                              ),
                            )
                          : Container(
                              color: Colors.grey.shade100,
                              child: Icon(
                                Icons.inventory_2_outlined,
                                color: Colors.grey.shade400,
                                size: 36,
                              ),
                            ),
                    ),
                    if (badges.isNotEmpty)
                      Positioned(
                        top: 8,
                        left: 8,
                        right: 48,
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            for (final badge in badges)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: _getBadgeColor(badge),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  badge.toString(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    if (originalPrice != null && originalPrice > price)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _alfaRed,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '-${((1 - price / originalPrice) * 100).round()}%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 36,
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _textDark,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (originalPrice != null && originalPrice > price)
                      Text(
                        'Rp ${_formatCurrency(originalPrice)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: Colors.grey.shade500,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    Text(
                      'Rp ${_formatCurrency(price)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: _alfaRed,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (rating > 0) ...[
                          Icon(
                            Icons.star_rounded,
                            size: 13,
                            color: Colors.amber.shade700,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            rating.toStringAsFixed(1),
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            '$soldCount terjual',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 34,
                      child: ElevatedButton(
                        onPressed: isAdding
                            ? null
                            : () => _addToCart(productId, cartVM),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _alfaRed,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.zero,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: isAdding
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                '+ Keranjang',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Color _getBadgeColor(dynamic badge) {
    final str = badge.toString().toLowerCase();
    if (str.contains('new') || str.contains('baru')) return _alfaBlue;
    if (str.contains('hot') || str.contains('populer')) return _alfaRed;
    if (str.contains('sale') || str.contains('diskon')) return Colors.orange;
    if (str.contains('best') || str.contains('terlaris')) return Colors.purple;
    return _alfaRed;
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 15.5,
        fontWeight: FontWeight.bold,
        color: _textDark,
      ),
    );
  }
}
