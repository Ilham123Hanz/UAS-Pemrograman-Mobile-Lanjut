// lib/screens/pesanan/pesanan_screen.dart
import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_constants.dart';
import '../../../widgets/custom_button.dart';
import '../../../viewmodels/auth_viewmodel.dart';
import '../../../services/api_service.dart';

class PesananScreen extends StatefulWidget {
  const PesananScreen({super.key});

  @override
  State<PesananScreen> createState() => _PesananScreenState();
}

class _PesananScreenState extends State<PesananScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final ApiService _apiService = ApiService();
  final Map<String, List<Map<String, dynamic>>> _ordersCache = {};
  final Map<String, bool> _loadingState = {};
  final Map<String, String?> _errorState = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _apiService.initialize().then((_) {
      if (!mounted) return;
      _loadHistories('Semua');
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _formatCurrency(double amount) {
    return amount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}.',
    );
  }

  String _resolveImageUrl(dynamic rawUrl) {
    final url = rawUrl?.toString() ?? '';
    if (url.isEmpty) return '';
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    final cleanPath = url.replaceFirst(RegExp(r'^/'), '');
    return 'https://mola.forloop.my.id/storage/$cleanPath';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(AppConstants.backgroundColorValue),
      appBar: AppBar(
        title: const Text('Pesanan Saya'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(AppConstants.textPrimaryValue),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(AppConstants.primaryColorValue),
          indicatorWeight: 3,
          labelColor: const Color(AppConstants.primaryColorValue),
          unselectedLabelColor: Colors.grey,
          labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          unselectedLabelStyle: const TextStyle(fontSize: 13),
          tabs: const [
            Tab(text: 'Semua'),
            Tab(text: 'Diproses'),
            Tab(text: 'Dikirim'),
            Tab(text: 'Selesai'),
          ],
        ),
      ),
      body: Consumer<AuthViewModel>(
        builder: (context, authVM, child) {
          if (authVM.isLoading) {
            return const Center(child: CircularProgressIndicator(color: Color(AppConstants.primaryColorValue)));
          }

          return TabBarView(
            controller: _tabController,
            children: [
              _buildOrderList('Semua', authVM),
              _buildOrderList('Diproses', authVM),
              _buildOrderList('Dikirim', authVM),
              _buildOrderList('Selesai', authVM),
            ],
          );
        },
      ),
    );
  }

  Widget _buildOrderList(String status, AuthViewModel authVM) {
    final isLoading = _loadingState[status] ?? false;
    final error = _errorState[status];
    final orders = _ordersCache[status] ?? [];

    if (isLoading && orders.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: Color(AppConstants.primaryColorValue)));
    }

    if (error != null && orders.isEmpty) {
      return _buildErrorState(status, error);
    }

    if (orders.isEmpty) {
      return _buildEmptyState(status);
    }

    return RefreshIndicator(
      color: const Color(AppConstants.primaryColorValue),
      onRefresh: () => _loadHistories(status),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: orders.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final order = orders[index];
          return _buildOrderCard(order);
        },
      ),
    );
  }

  Future<void> _loadHistories(String status) async {
    _loadingState[status] = true;
    _errorState[status] = null;
    if (mounted) setState(() {});

    try {
      final apiStatus = _mapStatusToApi(status);
      final data = await _apiService.getHistories(status: apiStatus);
      log('Histories response for $status: ${data.keys.toList()}');

      final List<Map<String, dynamic>> orders = [];
      final rawData = data['data'];
      if (rawData is List) {
        for (final item in rawData) {
          if (item is Map) orders.add(Map<String, dynamic>.from(item));
        }
      } else if (rawData is Map) {
        if (rawData['data'] is List) {
          for (final item in rawData['data']) {
            if (item is Map) orders.add(Map<String, dynamic>.from(item));
          }
        }
      }

      _ordersCache[status] = orders;
      log('Loaded ${orders.length} orders for $status');
    } on ApiException catch (e) {
      _errorState[status] = e.message;
      log('Load histories ERROR for $status: ${e.message}');
    } catch (e) {
      _errorState[status] = e.toString().replaceFirst('Exception: ', '');
      log('Load histories ERROR for $status: $e');
    } finally {
      _loadingState[status] = false;
      if (mounted) setState(() {});
    }
  }

  String? _mapStatusToApi(String? status) {
    switch (status) {
      case 'Diproses': return 'processing';
      case 'Dikirim': return 'shipped';
      case 'Selesai': return 'completed';
      default: return null;
    }
  }

  Widget _buildEmptyState(String status) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Belum ada pesanan ${status.toLowerCase()}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: const Color(AppConstants.textSecondaryValue),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Mulai belanja dan pesanan akan muncul di sini',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 24),
          CustomButton(
            text: 'Mulai Belanja',
            onPressed: () {
              // Navigate to shopping tab
            },
            width: 200,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String status, String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          Text(
            error,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => _loadHistories(status),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(AppConstants.primaryColorValue),
              foregroundColor: Colors.white,
            ),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final status = order['status']?.toString() ?? 'unknown';
    Color statusColor = Colors.grey;
    IconData statusIcon = Icons.info_outline;
    
    switch (status.toLowerCase()) {
      case 'processing':
      case 'diproses':
        statusColor = Colors.orange;
        statusIcon = Icons.hourglass_empty;
        break;
      case 'shipped':
      case 'dikirim':
        statusColor = Colors.blue;
        statusIcon = Icons.local_shipping_outlined;
        break;
      case 'completed':
      case 'selesai':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle_outline;
        break;
      case 'cancelled':
      case 'dibatalkan':
        statusColor = Colors.red;
        statusIcon = Icons.cancel_outlined;
        break;
    }

    final itemsList = order['items'] is List ? order['items'] as List : [];
    final orderImage = order['image']?.toString() ?? 
                       (itemsList.isNotEmpty && itemsList[0] is Map ? itemsList[0]['image']?.toString() : '');
    
    final itemsCount = order['total_items'] ?? order['items_count'] ?? itemsList.length;
    final total = double.tryParse((order['total_price'] ?? order['total'] ?? 0).toString()) ?? 0.0;
    final date = order['created_at']?.toString() ?? order['date']?.toString() ?? '';
    
    final formattedDate = _formatDate(date);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          _buildOrderHeader(order, status, statusColor, statusIcon),
          // Items Summary
          _buildOrderSummary(order, itemsCount, total, orderImage, formattedDate),
          // Order items detail
          _buildOrderItemsDetail(itemsList),
          // Footer
          _buildOrderFooter(order),
        ],
      ),
    );
  }

  Widget _buildOrderHeader(Map<String, dynamic> order, String status, Color statusColor, IconData statusIcon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade100),
        ),
      ),
      child: Row(
        children: [
          Text(
            order['id']?.toString() ?? order['order_number']?.toString() ?? 'ORD-${order['id']}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(AppConstants.textPrimaryValue),
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(statusIcon, size: 12, color: statusColor),
                const SizedBox(width: 4),
                Text(
                  status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummary(Map<String, dynamic> order, int itemsCount, double total, String? orderImage, String formattedDate) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _resolveImageUrl(orderImage).isNotEmpty
                    ? Image.network(
                        _resolveImageUrl(orderImage),
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 60,
                          height: 60,
                          color: Colors.grey.shade200,
                          child: Icon(Icons.image, color: Colors.grey.shade400),
                        ),
                      )
                    : Container(
                        width: 60,
                        height: 60,
                        color: Colors.grey.shade200,
                        child: Icon(Icons.inventory_2, color: Colors.grey.shade400),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$itemsCount item${itemsCount > 1 ? 's' : ''}',
                      style: TextStyle(
                        fontSize: 13,
                        color: const Color(AppConstants.textSecondaryValue),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formattedDate,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Rp ${_formatCurrency(total)}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(AppConstants.textPrimaryValue),
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () {},
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Detail',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(AppConstants.primaryColorValue),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final dateTime = DateTime.parse(dateStr);
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
      return '${dateTime.day} ${months[dateTime.month - 1]} ${dateTime.year}';
    } catch (_) {
      return dateStr;
    }
  }

  Widget _buildOrderItemsDetail(List itemsList) {
    final List<Widget> widgets = [];
    for (final item in itemsList) {
      if (item is! Map) continue;
      final itemMap = Map<String, dynamic>.from(item);
      widgets.add(
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _resolveImageUrl(itemMap['image'] ?? itemMap['product']?['image']).isNotEmpty
                    ? Image.network(
                        _resolveImageUrl(itemMap['image'] ?? itemMap['product']?['image']),
                        width: 50,
                        height: 50,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 50,
                          height: 50,
                          color: Colors.grey.shade200,
                          child: Icon(Icons.image, color: Colors.grey.shade400),
                        ),
                      )
                    : Container(
                        width: 50,
                        height: 50,
                        color: Colors.grey.shade200,
                        child: Icon(Icons.image, color: Colors.grey.shade400),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      itemMap['name']?.toString() ?? itemMap['product']?['name']?.toString() ?? 'Produk',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(AppConstants.textPrimaryValue),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Qty: ${itemMap['quantity'] ?? itemMap['qty'] ?? 1}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Rp ${_formatCurrency(double.tryParse((itemMap['price'] ?? itemMap['product']?['price'] ?? 0).toString()) ?? 0.0)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(AppConstants.textPrimaryValue),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'x${itemMap['quantity'] ?? itemMap['qty'] ?? 1}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(children: widgets),
    );
  }

  Widget _buildOrderFooter(Map<String, dynamic> order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.grey.shade100),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () {},
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(AppConstants.primaryColorValue),
                side: BorderSide(color: const Color(AppConstants.primaryColorValue)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: const Text('Beli Lagi'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(AppConstants.primaryColorValue),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: const Text('Detail Pesanan'),
            ),
          ),
        ],
      ),
    );
  }
}