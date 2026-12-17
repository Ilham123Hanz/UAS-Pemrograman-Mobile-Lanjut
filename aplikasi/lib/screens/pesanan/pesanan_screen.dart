// lib/screens/pesanan/pesanan_screen.dart
import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import '../../widgets/custom_button.dart';
import '../../services/api_service.dart';
import '../../services/local_history_service.dart';

class PesananScreen extends StatefulWidget {
  const PesananScreen({super.key});

  @override
  State<PesananScreen> createState() => _PesananScreenState();
}

class _PesananScreenState extends State<PesananScreen>
    with SingleTickerProviderStateMixin {
  static const List<String> _statuses = ['Semua', 'Diproses', 'Dikirim', 'Selesai'];

  late TabController _tabController;

  final ApiService _apiService = ApiService();
  final LocalHistoryService _localService = LocalHistoryService();
  final Map<String, List<Map<String, dynamic>>> _ordersCache = {};
  final Map<String, bool> _loadingState = {};
  final Map<String, String?> _errorState = {};

  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _statuses.length, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  /// Memuat semua tab satu per satu (berurutan), supaya proses sinkronisasi
  /// status lokal tidak berjalan bersamaan dan saling menimpa.
  Future<void> _loadAll() async {
    try {
      await _apiService.initialize();
    } catch (_) {
      // Riwayat lokal tetap bisa ditampilkan walaupun API belum siap
    }
    if (!mounted) return;
    for (final status in _statuses) {
      if (!mounted) return;
      await _loadHistories(status);
    }
    _schedulePollIfNeeded();
  }

  /// Kalau masih ada pesanan yang berstatus Diproses, cek lagi setiap 10 detik
  /// supaya perubahan ke Dikirim langsung terlihat tanpa refresh manual.
  Future<void> _schedulePollIfNeeded() async {
    _pollTimer?.cancel();
    final orders = await _localService.getLocalOrders();
    final waiting = orders.any((o) => (o['status'] ?? '').toString() == 'Diproses');
    if (!waiting || !mounted) return;
    _pollTimer = Timer(const Duration(seconds: 10), () {
      if (mounted) _loadAll();
    });
  }

  /// Pesanan dikonfirmasi diterima oleh customer.
  Future<void> _markReceived(String orderId) async {
    await _localService.updateOrderStatus(orderId, 'Selesai');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Terima kasih! Pesanan ditandai selesai.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    await _loadAll();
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
          tabs: [for (final s in _statuses) Tab(text: s)],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [for (final s in _statuses) _buildOrderList(s)],
      ),
    );
  }

  Widget _buildOrderList(String status) {
    final isLoading = _loadingState[status] ?? false;
    final error = _errorState[status];
    final orders = _ordersCache[status] ?? [];

    if (isLoading && orders.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Color(AppConstants.primaryColorValue)),
      );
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
        itemBuilder: (context, index) => _buildOrderCard(orders[index]),
      ),
    );
  }

  /// Memuat riwayat untuk satu tab: pesanan lokal (dari checkout) digabung
  /// dengan riwayat dari server. Error API hanya ditampilkan kalau tidak ada data sama sekali.
  Future<void> _loadHistories(String status) async {
    _loadingState[status] = true;
    _errorState[status] = null;
    if (mounted) setState(() {});

    // 1. Pesanan lokal dari checkout di perangkat ini.
    //    Status Diproses otomatis berubah ke Dikirim setelah 30 detik.
    final localAll = await _localService.syncLocalStatuses();
    final local = localAll.where((o) => _matchesStatus(o, status)).toList();

    // 2. Riwayat dari server (kalau tersedia)
    String? apiError;
    List<Map<String, dynamic>> remote = [];
    try {
      final data = await _apiService.getHistories(status: _mapStatusToApi(status));
      log('Histories response for $status: ${data.keys.toList()}');
      remote = _parseOrders(data);
    } on ApiException catch (e) {
      apiError = e.message;
      log('Load histories ERROR for $status: ${e.message}');
    } catch (e) {
      apiError = e.toString().replaceFirst('Exception: ', '');
      log('Load histories ERROR for $status: $e');
    }

    final merged = _mergeOrders(local, remote);
    _ordersCache[status] = merged;
    _errorState[status] = merged.isEmpty ? apiError : null;
    _loadingState[status] = false;
    if (mounted) setState(() {});
  }

  /// Mengambil daftar pesanan dari response API (`data` berupa list,
  /// atau `data.data` kalau dibungkus pagination).
  List<Map<String, dynamic>> _parseOrders(Map<String, dynamic> data) {
    final out = <Map<String, dynamic>>[];
    final rawData = data['data'];

    List<dynamic>? list;
    if (rawData is List) {
      list = rawData;
    } else if (rawData is Map && rawData['data'] is List) {
      list = rawData['data'] as List;
    }

    if (list != null) {
      for (final item in list) {
        if (item is Map) out.add(Map<String, dynamic>.from(item));
      }
    }
    return out;
  }

  /// Pesanan lokal ditampilkan lebih dulu, lalu pesanan dari server.
  /// Pesanan dengan id yang sama hanya muncul sekali.
  List<Map<String, dynamic>> _mergeOrders(
    List<Map<String, dynamic>> local,
    List<Map<String, dynamic>> remote,
  ) {
    final localIds = local.map((o) => (o['id'] ?? '').toString()).toSet();
    final uniqueRemote = remote
        .where((o) => !localIds.contains((o['id'] ?? '').toString()))
        .toList();
    return [...local, ...uniqueRemote];
  }

  /// Pesanan lokal memakai status Indonesia ('Diproses'),
  /// pesanan dari server memakai status Inggris ('processing').
  bool _matchesStatus(Map<String, dynamic> order, String tab) {
    if (tab == 'Semua') return true;
    final s = (order['status'] ?? '').toString().toLowerCase();
    switch (tab) {
      case 'Diproses':
        return s == 'diproses' || s == 'processing';
      case 'Dikirim':
        return s == 'dikirim' || s == 'shipped';
      case 'Selesai':
        return s == 'selesai' || s == 'completed';
      default:
        return false;
    }
  }

  String? _mapStatusToApi(String? status) {
    switch (status) {
      case 'Diproses':
        return 'processing';
      case 'Dikirim':
        return 'shipped';
      case 'Selesai':
        return 'completed';
      default:
        return null;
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
            status == 'Semua'
                ? 'Belum ada pesanan semua'
                : 'Belum ada pesanan ${status.toLowerCase()}',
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

    // Pesanan lokal memakai 'itemsList', pesanan dari server memakai 'items'
    final rawItems = order['items'] ?? order['itemsList'];
    final itemsList = rawItems is List ? rawItems : const [];

    // Gambar utama: dari pesanan lokal ('image'), atau dari item pertama
    final localImage = order['image']?.toString() ?? '';
    final firstItemImage = itemsList.isNotEmpty && itemsList[0] is Map
        ? itemsList[0]['image']?.toString() ?? ''
        : '';
    final orderImage = localImage.isNotEmpty ? localImage : firstItemImage;

    final itemsCount = order['total_items'] ??
        order['items_count'] ??
        order['productCount'] ??
        itemsList.length;
    final total = double.tryParse(
          (order['total_price'] ?? order['total'] ?? 0).toString(),
        ) ??
        0.0;
    final date = order['created_at']?.toString() ??
        order['createdAtIso']?.toString() ??
        order['date']?.toString() ??
        '';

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
          _buildOrderHeader(order, status, statusColor, statusIcon),
          _buildOrderSummary(itemsCount, total, orderImage, formattedDate),
          _buildOrderItemsDetail(itemsList),
          _buildOrderFooter(order),
        ],
      ),
    );
  }

  Widget _buildOrderHeader(
    Map<String, dynamic> order,
    String status,
    Color statusColor,
    IconData statusIcon,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade100),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              order['id']?.toString() ?? order['order_number']?.toString() ?? '-',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(AppConstants.textPrimaryValue),
              ),
            ),
          ),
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

  Widget _buildOrderSummary(
    dynamic itemsCount,
    double total,
    String orderImage,
    String formattedDate,
  ) {
    final imageUrl = _resolveImageUrl(orderImage);
    final count = int.tryParse(itemsCount.toString()) ?? 0;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: imageUrl.isNotEmpty
                ? Image.network(
                    imageUrl,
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
                  '$count item${count > 1 ? 's' : ''}',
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
          Text(
            'Rp ${_formatCurrency(total)}',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(AppConstants.textPrimaryValue),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final dateTime = DateTime.parse(dateStr);
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
        'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
      ];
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
      final product = itemMap['product'] is Map
          ? Map<String, dynamic>.from(itemMap['product'] as Map)
          : <String, dynamic>{};

      final imageUrl = _resolveImageUrl(itemMap['image'] ?? product['image']);
      final qty = itemMap['quantity'] ?? itemMap['qty'] ?? 1;
      final price = double.tryParse(
            (itemMap['price'] ?? product['price'] ?? 0).toString(),
          ) ??
          0.0;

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
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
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
                      (itemMap['name'] ?? product['name'] ?? 'Produk').toString(),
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
                      'Qty: $qty',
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
                    'Rp ${_formatCurrency(price)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(AppConstants.textPrimaryValue),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'x$qty',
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

    if (widgets.isEmpty) return const SizedBox.shrink();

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
    final status = (order['status'] ?? '').toString().toLowerCase();
    final isLocal = order['source'] == 'local';
    final canConfirm = isLocal && (status == 'dikirim' || status == 'shipped');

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
              onPressed: canConfirm
                  ? () => _markReceived(order['id'].toString())
                  : () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(AppConstants.primaryColorValue),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(canConfirm ? 'Pesanan Sudah Diterima' : 'Detail Pesanan'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
