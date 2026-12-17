// lib/screens/pesanan/pesanan_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/api_service.dart';
import '../../services/local_history_service.dart';
import '../../viewmodels/cart_viewmodel.dart';
import '../cart/cart_list_screen.dart';

class PesananScreen extends StatefulWidget {
  const PesananScreen({super.key});

  @override
  State<PesananScreen> createState() => _PesananScreenState();
}

class _PesananScreenState extends State<PesananScreen>
    with SingleTickerProviderStateMixin {
  static const Color _alfaRed = Color(0xFFD00B1C);
  static const Color _alfaBlue = Color(0xFF1565C0);
  static const Color _alfaTealBorder = Color(0xFF00838F);
  static const Color _bgGrey = Color(0xFFF5F5F5);
  static const Color _textDark = Color(0xFF212121);
  static const Color _textMuted = Color(0xFF757575);

  late TabController _tabController;
  final ApiService _apiService = ApiService();
  final LocalHistoryService _localHistoryService = LocalHistoryService();

  bool _isLoading = true;
  String? _reorderingOrderId;
  OrderList _allOrders = [];

  String _selectedStatus = 'Semua Status';
  String _selectedType = 'Semua Jenis Transaksi';
  String _selectedDate = 'Semua Tanggal';

  final List<String> _statusOptions = [
    'Semua Status',
    'Diproses',
    'Dikirim',
    'Selesai',
    'Dibatalkan oleh System',
  ];

  final List<String> _typeOptions = [
    'Semua Jenis Transaksi',
    'Dikirim ke Alamat',
    'Ambil di Toko',
  ];

  final List<String> _dateOptions = [
    'Semua Tanggal',
    '7 Hari Terakhir',
    '30 Hari Terakhir',
    '90 Hari Terakhir',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {});
      }
    });
    _loadHistories();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<CartViewModel>(context, listen: false).loadCart();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadHistories() async {
    setState(() => _isLoading = true);

    final localOrders = await _localHistoryService.getLocalOrders();
    final localIds = localOrders.map((o) => (o['id'] ?? '').toString()).toSet();

    try {
      final response = await _apiService.getHistories();
      final rawData = response['data'];
      List<dynamic> list = [];

      if (rawData is List) {
        list = rawData;
      } else if (rawData is Map) {
        if (rawData['histories'] is List) {
          list = rawData['histories'] as List<dynamic>;
        } else if (rawData['data'] is List) {
          list = rawData['data'] as List<dynamic>;
        }
      }

      if (list.isNotEmpty) {
        final apiOrders = list
            .whereType()
            .map((item) => _mapApiOrderToUi(item))
            .where((o) => !localIds.contains((o['id'] ?? '').toString()))
            .toList();
        _allOrders = [...localOrders, ...apiOrders];
      } else {
        final fallbacks = _getFallbackOrders()
            .where((o) => !localIds.contains((o['id'] ?? '').toString()))
            .toList();
        _allOrders = [...localOrders, ...fallbacks];
      }
    } catch (_) {
      final fallbacks = _getFallbackOrders()
          .where((o) => !localIds.contains((o['id'] ?? '').toString()))
          .toList();
      _allOrders = [...localOrders, ...fallbacks];
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  OrderMap _mapApiOrderToUi(Map raw) {
    final map = OrderMap.from(raw);
    final rawItems = map['items'] ?? map['details'];
    final itemsSource = rawItems is List ? rawItems : const [];

    final OrderList mappedItems = [];
    for (final it in itemsSource) {
      if (it is! Map) continue;
      final itemMap = OrderMap.from(it);
      final OrderMap product = itemMap['product'] is Map
          ? OrderMap.from(itemMap['product'] as Map)
          : {};

      mappedItems.add({
        'product_id':
            int.tryParse(
              (itemMap['product_id'] ?? product['id'] ?? 1).toString(),
            ) ??
            1,
        'name': product['name'] ?? itemMap['product_name'] ?? 'Produk Belanja',
        'qty':
            int.tryParse(
              (itemMap['quantity'] ?? itemMap['qty'] ?? 1).toString(),
            ) ??
            1,
        'price':
            double.tryParse(
              (itemMap['price'] ?? product['price'] ?? 0).toString(),
            ) ??
            0.0,
        'image': _resolveImageUrl(
          (product['image_url'] ?? product['image'] ?? itemMap['image'])
              ?.toString(),
        ),
      });
    }

    final firstItemName = mappedItems.isNotEmpty
        ? mappedItems.first['name'].toString()
        : (map['title']?.toString() ?? 'Pesanan Belanja');

    final firstItemImage = mappedItems.isNotEmpty
        ? mappedItems.first['image'].toString()
        : _resolveImageUrl(map['image']?.toString());

    final totalProducts = mappedItems.fold<int>(
      0,
      (sum, el) => sum + (int.tryParse((el['qty'] ?? 1).toString()) ?? 1),
    );

    return {
      'id': (map['order_code'] ?? map['code'] ?? 'O-${map['id'] ?? '261105'}')
          .toString(),
      'channel': (map['channel'] ?? 'app').toString(),
      'date':
          (map['created_at_formatted'] ??
                  map['created_at'] ??
                  '05 Nov 2026 - 19:48 WIB')
              .toString(),
      'createdAtIso': map['created_at']?.toString(),
      'deliveryType': (map['delivery_type'] ?? 'Dikirim ke Alamat').toString(),
      'shipmentText': (map['shipment_info'] ?? '1 Pengiriman').toString(),
      'status': _normalizeStatus((map['status'] ?? 'Selesai').toString()),
      'mainProduct': firstItemName,
      'productCount': totalProducts > 0 ? totalProducts : 1,
      'image': firstItemImage,
      'total':
          double.tryParse(
            (map['total_price'] ?? map['total'] ?? 0).toString(),
          ) ??
          0.0,
      'paymentMethod': map['payment_method']?.toString(),
      'address': map['address']?.toString(),
      'itemsList': mappedItems,
    };
  }

  String _normalizeStatus(String rawStatus) {
    final lower = rawStatus.toLowerCase();
    if (lower.contains('cancel') || lower.contains('batal')) {
      return 'Dibatalkan oleh System';
    }
    if (lower.contains('process') ||
        lower.contains('proses') ||
        lower.contains('pending')) {
      return 'Diproses';
    }
    if (lower.contains('ship') || lower.contains('kirim')) {
      return 'Dikirim';
    }
    if (lower.contains('done') ||
        lower.contains('complete') ||
        lower.contains('selesai')) {
      return 'Selesai';
    }
    return rawStatus;
  }

  String _resolveImageUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.isEmpty) return '';
    if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
      return rawUrl;
    }
    final cleanPath = rawUrl.replaceFirst(RegExp(r'^/'), '');
    return 'https://mola.forloop.my.id/storage/$cleanPath';
  }

  OrderList _getFallbackOrders() {
    return [
      {
        'id': 'O-261105-AGTBJBG',
        'channel': 'app',
        'date': '05 Nov 2026 - 19:48 WIB',
        'deliveryType': 'Dikirim ke Alamat',
        'shipmentText': '1 Pengiriman',
        'status': 'Dibatalkan oleh System',
        'mainProduct': 'Cadbury Dairy Milk Cokelat Susu 62 g',
        'productCount': 3,
        'image': '',
        'total': 45500.0,
        'itemsList': [
          {
            'product_id': 1,
            'name': 'Cadbury Dairy Milk Cokelat Susu 62 g',
            'qty': 2,
            'price': 15500.0,
            'image': '',
          },
          {
            'product_id': 2,
            'name': 'Ultra Milk Susu UHT Coklat Kotak 250 ml',
            'qty': 1,
            'price': 14500.0,
            'image': '',
          },
        ],
      },
      {
        'id': 'O-261030-AGHXNTF',
        'channel': 'app',
        'date': '30 Okt 2026 - 18:47 WIB',
        'deliveryType': 'Dikirim ke Alamat',
        'shipmentText': '1 Pengiriman',
        'status': 'Dibatalkan oleh System',
        'mainProduct': 'Grand Air Mineral Galon (Isi Ulang) 19 L',
        'productCount': 1,
        'image': '',
        'total': 21000.0,
        'itemsList': [
          {
            'product_id': 3,
            'name': 'Grand Air Mineral Galon (Isi Ulang) 19 L',
            'qty': 1,
            'price': 21000.0,
            'image': '',
          },
        ],
      },
      {
        'id': 'O-261025-AGKLMN2',
        'channel': 'app',
        'date': '25 Okt 2026 - 14:15 WIB',
        'deliveryType': 'Dikirim ke Alamat',
        'shipmentText': '1 Pengiriman',
        'status': 'Selesai',
        'mainProduct': 'Aqua Air Mineral Botol 600 ml',
        'productCount': 4,
        'image': '',
        'total': 16800.0,
        'itemsList': [
          {
            'product_id': 4,
            'name': 'Aqua Air Mineral Botol 600 ml',
            'qty': 4,
            'price': 4200.0,
            'image': '',
          },
        ],
      },
      {
        'id': 'T-261020-STR0019',
        'channel': 'store',
        'date': '20 Okt 2026 - 11:20 WIB',
        'deliveryType': 'Ambil di Toko',
        'shipmentText': 'Alfamart Way Halim',
        'status': 'Selesai',
        'mainProduct': 'Tehbotol Sosro Kotak 250 ml',
        'productCount': 2,
        'image': '',
        'total': 9800.0,
        'itemsList': [
          {
            'product_id': 5,
            'name': 'Tehbotol Sosro Kotak 250 ml',
            'qty': 2,
            'price': 4900.0,
            'image': '',
          },
        ],
      },
    ];
  }

  DateTime? _parseOrderDate(OrderMap order) {
    final iso = order['createdAtIso']?.toString();
    if (iso != null && iso.isNotEmpty) {
      final parsedIso = DateTime.tryParse(iso);
      if (parsedIso != null) return parsedIso;
    }

    final rawDate = order['date']?.toString() ?? '';
    final direct = DateTime.tryParse(rawDate);
    if (direct != null) return direct;

    final match = RegExp(r'(\d{1,2})\s+([A-Za-z]+)\s+(\d{4})')
        .firstMatch(rawDate);
    if (match == null) return null;

    const months = {
      'jan': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4,
      'mei': 5,
      'may': 5,
      'jun': 6,
      'jul': 7,
      'agu': 8,
      'aug': 8,
      'sep': 9,
      'okt': 10,
      'oct': 10,
      'nov': 11,
      'des': 12,
      'dec': 12,
    };

    final day = int.tryParse(match.group(1) ?? '');
    final monthText = (match.group(2) ?? '').toLowerCase();
    final monthKey = monthText.length >= 3
        ? monthText.substring(0, 3)
        : monthText;
    final month = months[monthKey];
    final year = int.tryParse(match.group(3) ?? '');

    if (day == null || month == null || year == null) return null;
    return DateTime(year, month, day);
  }

  bool _matchesDateFilter(OrderMap order) {
    if (_selectedDate == 'Semua Tanggal') return true;
    final orderDate = _parseOrderDate(order);
    if (orderDate == null) return false;

    final diffDays = DateTime.now().difference(orderDate).inDays;
    if (_selectedDate == '7 Hari Terakhir') return diffDays <= 7;
    if (_selectedDate == '30 Hari Terakhir') return diffDays <= 30;
    if (_selectedDate == '90 Hari Terakhir') return diffDays <= 90;
    return true;
  }

  OrderList _getFilteredOrders(String channel) {
    return _allOrders.where((order) {
      final matchChannel = order['channel'] == channel;
      final matchStatus =
          _selectedStatus == 'Semua Status' ||
          order['status'] == _selectedStatus;
      final matchType =
          _selectedType == 'Semua Jenis Transaksi' ||
          order['deliveryType'] == _selectedType;
      return matchChannel &&
          matchStatus &&
          matchType &&
          _matchesDateFilter(order);
    }).toList();
  }

  String _formatCurrency(double amount) {
    return amount
        .toStringAsFixed(0)
        .replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  Future<void> _openCart() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CartListScreen()),
    );
    if (mounted) {
      await _loadHistories();
    }
  }

  Future<void> _handleBeliLagi(OrderMap order) async {
    final rawItems = order['itemsList'];
    if (rawItems is! List || rawItems.isEmpty) return;

    final cartVM = Provider.of<CartViewModel>(context, listen: false);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _reorderingOrderId = order['id'].toString());

    int addedCount = 0;
    String? lastError;

    try {
      for (final rawItem in rawItems) {
        if (rawItem is! Map) continue;
        final item = OrderMap.from(rawItem);
        final productId =
            int.tryParse((item['product_id'] ?? 1).toString()) ?? 1;
        final qty = int.tryParse((item['qty'] ?? 1).toString()) ?? 1;

        final success = await cartVM.addToCart(productId, qty);
        if (success) {
          addedCount++;
        } else {
          lastError = cartVM.errorMessage;
        }
      }

      if (!mounted) return;

      if (addedCount == rawItems.length) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              '$addedCount produk dari pesanan ${order['id']} ditambahkan ke keranjang',
            ),
            backgroundColor: const Color(0xFF2E7D32),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Lihat Keranjang',
              textColor: Colors.white,
              onPressed: () {
                navigator
                    .push(
                      MaterialPageRoute(builder: (_) => const CartListScreen()),
                    )
                    .then((_) {
                      if (mounted) _loadHistories();
                    });
              },
            ),
          ),
        );
      } else if (addedCount > 0) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              '$addedCount dari ${rawItems.length} produk ditambahkan. ${lastError ?? ''}',
            ),
            backgroundColor: const Color(0xFFEF6C00),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Lihat Keranjang',
              textColor: Colors.white,
              onPressed: () {
                navigator
                    .push(
                      MaterialPageRoute(builder: (_) => const CartListScreen()),
                    )
                    .then((_) {
                      if (mounted) _loadHistories();
                    });
              },
            ),
          ),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Gagal menambahkan ke keranjang: ${lastError ?? 'Periksa koneksi atau status login'}',
            ),
            backgroundColor: _alfaRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menambahkan ke keranjang: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: _alfaRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _reorderingOrderId = null);
      }
    }
  }

  void _showFilterBottomSheet({
    required String title,
    required List<String> options,
    required String currentValue,
    required ValueChanged<String> onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _textDark,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, size: 20),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                for (final option in options)
                  ListTile(
                    title: Text(
                      option,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: option == currentValue
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: option == currentValue ? _alfaBlue : _textDark,
                      ),
                    ),
                    trailing: option == currentValue
                        ? const Icon(Icons.check_circle, color: _alfaBlue)
                        : null,
                    onTap: () {
                      onSelected(option);
                      Navigator.pop(context);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showOrderDetailSheet(OrderMap order) {
    final rawItems = order['itemsList'];
    final items = rawItems is List ? rawItems : const [];
    final paymentMethod = order['paymentMethod']?.toString();
    final address = order['address']?.toString();
    final note = order['note']?.toString();
    final subtotal = order['subtotal'] != null
        ? double.tryParse(order['subtotal'].toString())
        : null;
    final shippingFee = order['shippingFee'] != null
        ? double.tryParse(order['shippingFee'].toString())
        : null;
    final total = double.tryParse((order['total'] ?? 0).toString()) ?? 0.0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Detail Transaksi',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: _textDark,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 8),
                _detailRow('No. Pesanan', order['id'].toString()),
                _detailRow('Tanggal', order['date'].toString()),
                _detailRow('Status', order['status'].toString()),
                _detailRow('Pengiriman', order['deliveryType'].toString()),
                if (address != null && address.isNotEmpty)
                  _detailRow(
                    order['channel'] == 'store' ? 'Toko' : 'Alamat',
                    address,
                  ),
                if (paymentMethod != null && paymentMethod.isNotEmpty)
                  _detailRow('Pembayaran', paymentMethod),
                if (note != null && note.isNotEmpty)
                  _detailRow('Catatan', note),
                const SizedBox(height: 12),
                const Text(
                  'Daftar Produk',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _textDark,
                  ),
                ),
                const SizedBox(height: 8),
                for (final raw in items)
                  if (raw is Map)
                    Builder(
                      builder: (_) {
                        final item = OrderMap.from(raw);
                        final itemPrice =
                            double.tryParse((item['price'] ?? 0).toString()) ??
                            0.0;
                        final itemQty =
                            int.tryParse((item['qty'] ?? 1).toString()) ?? 1;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${item['name']} (${itemQty}x)',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: _textDark,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Rp ${_formatCurrency(itemPrice * itemQty)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _textDark,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                const Divider(height: 24),
                if (subtotal != null)
                  _detailRow(
                    'Subtotal Produk',
                    'Rp ${_formatCurrency(subtotal)}',
                  ),
                if (shippingFee != null)
                  _detailRow(
                    'Biaya Pengiriman',
                    shippingFee == 0
                        ? 'Gratis'
                        : 'Rp ${_formatCurrency(shippingFee)}',
                  ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Pembayaran',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: _textDark,
                      ),
                    ),
                    Text(
                      'Rp ${_formatCurrency(total)}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _alfaRed,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _handleBeliLagi(order);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _alfaRed,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Beli Lagi',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: _textMuted)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgGrey,
      appBar: AppBar(
        title: const Text(
          'Riwayat Pesanan',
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
                onPressed: _openCart,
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
              tabs: const [
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.smartphone_outlined, size: 18),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Transaksi di Aplikasi',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.storefront_outlined, size: 18),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Transaksi di Toko',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          _buildFilterRow(),
          _buildEReceiptBanner(),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: _alfaRed),
                  )
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildOrderListView('app'),
                      _buildOrderListView('store'),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow() {
    return Container(
      color: _bgGrey,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterPill(
              label: _selectedStatus,
              isActive: _selectedStatus != 'Semua Status',
              onTap: () => _showFilterBottomSheet(
                title: 'Pilih Status Pesanan',
                options: _statusOptions,
                currentValue: _selectedStatus,
                onSelected: (val) => setState(() => _selectedStatus = val),
              ),
            ),
            const SizedBox(width: 8),
            _buildFilterPill(
              label: _selectedType,
              isActive: _selectedType != 'Semua Jenis Transaksi',
              onTap: () => _showFilterBottomSheet(
                title: 'Pilih Jenis Transaksi',
                options: _typeOptions,
                currentValue: _selectedType,
                onSelected: (val) => setState(() => _selectedType = val),
              ),
            ),
            const SizedBox(width: 8),
            _buildFilterPill(
              label: _selectedDate,
              isActive: _selectedDate != 'Semua Tanggal',
              onTap: () => _showFilterBottomSheet(
                title: 'Pilih Rentang Tanggal',
                options: _dateOptions,
                currentValue: _selectedDate,
                onSelected: (val) => setState(() => _selectedDate = val),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterPill({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isActive ? _alfaBlue.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? _alfaBlue : Colors.grey.shade300,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                color: isActive ? _alfaBlue : _textDark,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down,
              size: 16,
              color: isActive ? _alfaBlue : _textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEReceiptBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _alfaTealBorder, width: 1.2),
      ),
      child: const Text(
        'E-receipt tersedia selama 90 hari sejak tanggal cetak',
        style: TextStyle(
          fontSize: 12.5,
          color: _textDark,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildOrderListView(String channel) {
    final orders = _getFilteredOrders(channel);

    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 64,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 12),
              const Text(
                'Belum ada riwayat transaksi',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Transaksi kamu akan muncul di halaman ini.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: _textMuted),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: _alfaRed,
      onRefresh: _loadHistories,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        itemCount: orders.length,
        itemBuilder: (context, index) => _buildAlfagiftOrderCard(orders[index]),
      ),
    );
  }

  Widget _buildAlfagiftOrderCard(OrderMap order) {
    final status = order['status'].toString();
    final isCancelled = status.toLowerCase().contains('batal');
    final isDone = status.toLowerCase() == 'selesai';
    final isStore = order['channel'] == 'store';
    final isReordering = _reorderingOrderId == order['id'].toString();

    final Color badgeBg = isCancelled
        ? const Color(0xFFFFEBEE)
        : isDone
        ? const Color(0xFFE8F5E9)
        : const Color(0xFFFFF3E0);
    final Color badgeText = isCancelled
        ? const Color(0xFFC62828)
        : isDone
        ? const Color(0xFF2E7D32)
        : const Color(0xFFEF6C00);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: InkWell(
        onTap: () => _showOrderDetailSheet(order),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _alfaRed.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isStore ? Icons.storefront : Icons.delivery_dining,
                      color: _alfaRed,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order['date'].toString(),
                          style: const TextStyle(
                            fontSize: 12,
                            color: _textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${order['deliveryType']} • ${order['shipmentText']}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Divider(height: 20, color: Colors.grey.shade200),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: order['image'].toString().isNotEmpty
                          ? Image.network(
                              order['image'].toString(),
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.shopping_bag_outlined,
                                color: _alfaRed,
                                size: 30,
                              ),
                            )
                          : const Icon(
                              Icons.shopping_bag_outlined,
                              color: _alfaRed,
                              size: 30,
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: badgeText,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          order['id'].toString(),
                          style: const TextStyle(
                            fontSize: 12,
                            color: _textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          order['mainProduct'].toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: _textDark,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${order['productCount']} Produk',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: _textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: isReordering ? null : () => _handleBeliLagi(order),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _alfaRed,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: isReordering
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Beli Lagi',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
