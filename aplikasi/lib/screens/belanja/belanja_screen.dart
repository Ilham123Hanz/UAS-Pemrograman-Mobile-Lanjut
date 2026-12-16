// lib/screens/belanja/belanja_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/cart_viewmodel.dart';
import '../../services/api_service.dart';
import '../../models/cart.dart';
import '../../models/user.dart';
import '../../constants/app_constants.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/brand_background.dart';
import '../../widgets/brand_logo.dart';

class BelanjaScreen extends StatefulWidget {
  const BelanjaScreen({super.key});

  @override
  State<BelanjaScreen> createState() => _BelanjaScreenState();
}

class _BelanjaScreenState extends State<BelanjaScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApiService _apiService = ApiService();
  
  // Product data
  Map<String, dynamic>? _productsData;
  bool _isLoading = false;
  String? _errorMessage;
  int _currentPage = 1;
  String? _searchQuery;
  int? _selectedCategoryId;
  
  // Scroll controller for pagination
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _apiService.initialize().then((_) => _loadProducts());
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      _loadMoreProducts();
    }
  }

  Future<void> _loadProducts({bool refresh = false}) async {
    if (refresh) {
      _currentPage = 1;
      _hasMore = true;
    }
    if (_isLoading && !refresh) return;
    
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
      if (refresh) {
        setState(() => _productsData = data);
      } else {
        setState(() {
          if (_productsData == null) {
            _productsData = data;
          } else {
            final newProducts = data['data'] as List? ?? [];
            _productsData!['data'] = [...(_productsData!['data'] as List), ...newProducts];
          }
          _hasMore = (data['next_page_url'] != null);
        });
      }
      _currentPage++;
    } catch (e) {
      setState(() => _errorMessage = e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() => _isLoading = false);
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
      setState(() {
        final newProducts = data['data'] as List? ?? [];
        _productsData!['data'] = [...(_productsData!['data'] as List), ...newProducts];
        _hasMore = (data['next_page_url'] != null);
        _currentPage++;
      });
    } catch (e) {
      // Ignore load more errors
    } finally {
      setState(() => _isLoadingMore = false);
    }
  }

  String _formatCurrency(double amount) {
    return amount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }

  Future<void> _addToCart(int productId, CartViewModel cartVM) async {
    final success = await cartVM.addToCart(productId, 1);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produk ditambahkan ke keranjang'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(cartVM.errorMessage ?? 'Gagal menambah ke keranjang'),
          backgroundColor: const Color(AppConstants.errorColorValue),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(AppConstants.backgroundColorValue),
      appBar: AppBar(
        title: const Text('Belanja'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(AppConstants.textPrimaryValue),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(AppConstants.primaryColorValue),
          labelColor: const Color(AppConstants.primaryColorValue),
          unselectedLabelColor: Colors.grey,
          labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontSize: 12),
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
      onRefresh: () => _loadProducts(refresh: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search Bar
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Cari produk...',
                  prefixIcon: Icon(Icons.search, color: Colors.grey.shade500),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onChanged: (value) {
                  _searchQuery = value.isEmpty ? null : value;
                  _loadProducts(refresh: true);
                },
              ),
            ),
            const SizedBox(height: 16),

            // Banner Carousel (mock)
            _buildBannerCarousel(),
            const SizedBox(height: 24),

            // Category Grid
            _buildSectionTitle('Belanja Berdasarkan Kategori'),
            const SizedBox(height: 12),
            _buildCategoryGrid(),
            const SizedBox(height: 24),

            // Recommended Products
            _buildSectionTitle('Rekomendasi Untuk Kamu'),
            const SizedBox(height: 12),
            _buildProductGrid(),
          ],
        ),
      ),
    );
  }

  Widget _buildBannerCarousel() {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [
            const Color(AppConstants.primaryColorValue),
            const Color(AppConstants.secondaryColorValue),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(AppConstants.primaryColorValue).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative elements
          Positioned(
            top: -40,
            right: -40,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.1),
              ),
            ),
          ),
          Positioned(
            bottom: -30,
            left: -30,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.05),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'PALING MURAH SEJAGAT',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'DOUBLE A Poin',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Penyelamat Tanggal Tua',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildBannerChip('VOUCHER GAK ABIS-ABIS'),
                    const SizedBox(width: 8),
                    _buildBannerChip('BEBAS ONGKIR'),
                    const SizedBox(width: 8),
                    _buildBannerChip('A-POIN NAMBAH TERUS'),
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildCategoryGrid() {
    final categories = [
      {'icon': Icons.face_retouching_natural, 'label': 'Kecantikan', 'color': Colors.pink},
      {'icon': Icons.local_grocery_store, 'label': 'Makanan & Minuman', 'color': Colors.orange},
      {'icon': Icons.phone_android, 'label': 'Elektronik', 'color': Colors.blue},
      {'icon': Icons.home_outlined, 'label': 'Rumah Tangga', 'color': Colors.green},
      {'icon': Icons.checkroom, 'label': 'Fashion', 'color': Colors.purple},
      {'icon': Icons.sports_esports, 'label': 'Olahraga', 'color': Colors.red},
      {'icon': Icons.toys, 'label': 'Mainan', 'color': Colors.teal},
      {'icon': Icons.medical_services, 'label': 'Kesehatan', 'color': Colors.indigo},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1,
      ),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final cat = categories[index];
        return InkWell(
          onTap: () {
            _selectedCategoryId = index + 1;
            _loadProducts(refresh: true);
            _tabController.animateTo(1); // Switch to Produk Online tab
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: (cat['color'] as Color).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    cat['icon'] as IconData,
                    color: cat['color'] as Color,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  cat['label'] as String,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(AppConstants.textPrimaryValue),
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
      onRefresh: () => _loadProducts(refresh: true),
      child: _buildProductListView(),
    );
  }

  Widget _buildProductListView() {
    if (_isLoading && _productsData == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(_errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => _loadProducts(refresh: true),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    final products = _productsData?['data'] as List? ?? [];

    if (products.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              'Belum ada produk',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemCount: products.length + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= products.length) {
          return const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()));
        }
        final product = products[index] as Map<String, dynamic>;
        return _buildProductCard(product);
      },
    );
  }

  Widget _buildProductGrid() {
    final products = _productsData?['data'] as List? ?? [];
    
    if (products.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.72,
          ),
          itemCount: products.length > 4 ? 4 : products.length,
          itemBuilder: (context, index) {
            final product = products[index] as Map<String, dynamic>;
            return _buildProductCard(product);
          },
        ),
        if (products.length > 4) ...[
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: () => _tabController.animateTo(1),
              child: Text(
                'Lihat Semua (${products.length} produk)',
                style: TextStyle(
                  color: const Color(AppConstants.primaryColorValue),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildProductCard(Map<String, dynamic> product) {
    final imageUrl = product['image'] as String?;
    final name = product['name'] as String? ?? 'Produk';
    final price = (product['price'] as num?)?.toDouble() ?? 0.0;
    final originalPrice = (product['original_price'] as num?)?.toDouble();
    final rating = (product['rating'] as num?)?.toDouble() ?? 0.0;
    final soldCount = product['sold_count'] as int? ?? 0;
    final badges = product['badges'] as List? ?? [];
    final productId = product['id'] as int? ?? 0;

    return Consumer<CartViewModel>(
      builder: (context, cartVM, child) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image with badges
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: imageUrl != null && imageUrl.isNotEmpty
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              errorBuilder: (_, __, ___) => Container(
                                color: Colors.grey.shade200,
                                child: Icon(Icons.image, color: Colors.grey.shade400),
                              ),
                            )
                          : Container(
                              color: Colors.grey.shade200,
                              child: Icon(Icons.inventory_2, color: Colors.grey.shade400),
                            ),
                    ),
                  ),
                  // Badges
                  if (badges.isNotEmpty)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: badges.map((badge) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: _getBadgeColor(badge),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              badge.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  // Discount badge
                  if (originalPrice != null && originalPrice > price)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(AppConstants.errorColorValue),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '-${((1 - price / originalPrice) * 100).round()}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              // Product Info
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(AppConstants.textPrimaryValue),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (originalPrice != null && originalPrice > price) ...[
                          Text(
                            'Rp ${_formatCurrency(originalPrice)}',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          'Rp ${_formatCurrency(price)}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: const Color(AppConstants.primaryColorValue),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (rating > 0) ...[
                          Icon(Icons.star_rounded, size: 12, color: Colors.amber.shade700),
                          const SizedBox(width: 2),
                          Text(
                            rating.toStringAsFixed(1),
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          '$soldCount terjual',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 36,
                      child: ElevatedButton(
                        onPressed: () => _addToCart(productId, cartVM),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(AppConstants.primaryColorValue),
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          '+ Keranjang',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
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
    if (str.contains('new') || str.contains('baru')) return Colors.blue;
    if (str.contains('hot') || str.contains('populer')) return Colors.red;
    if (str.contains('sale') || str.contains('diskon')) return Colors.orange;
    if (str.contains('best') || str.contains('terlaris')) return Colors.purple;
    return const Color(AppConstants.primaryColorValue);
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: const Color(AppConstants.textPrimaryValue),
      ),
    );
  }
}