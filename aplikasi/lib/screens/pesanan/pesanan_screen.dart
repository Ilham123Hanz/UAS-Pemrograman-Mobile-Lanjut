// lib/screens/pesanan/pesanan_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../constants/app_constants.dart';
import '../../../widgets/custom_button.dart';
import '../../../viewmodels/auth_viewmodel.dart';

class PesananScreen extends StatefulWidget {
  const PesananScreen({super.key});

  @override
  State<PesananScreen> createState() => _PesananScreenState();
}

class _PesananScreenState extends State<PesananScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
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
    final orders = _getMockOrders(status);

    if (orders.isEmpty) {
      return _buildEmptyState(status);
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final order = orders[index];
        return _buildOrderCard(order);
      },
    );
  }

  List<Map<String, dynamic>> _getMockOrders(String filter) {
    final allOrders = [
      {
        'id': 'ORD-2024001',
        'date': '15 Des 2024',
        'items': 3,
        'total': 150000.0,
        'status': 'Semua',
        'image': 'https://via.placeholder.com/80x80/007BFF/FFFFFF?text=ORDER+1',
        'itemsList': [
          {'name': 'Aqua Air Mineral', 'qty': 2, 'price': 5000, 'image': 'https://via.placeholder.com/60x60/00FF00/FFFFFF?text=AQUA'},
          {'name': 'Ultra Milk Susu UHT', 'qty': 1, 'price': 9500, 'image': 'https://via.placeholder.com/60x60/FFD700/FFFFFF?text=MILK'},
        ],
      },
      {
        'id': 'ORD-2024002',
        'date': '14 Des 2024',
        'items': 1,
        'total': 45000.0,
        'status': 'Diproses',
        'image': 'https://via.placeholder.com/80x80/FF8C00/FFFFFF?text=ORDER+2',
        'itemsList': [
          {'name': 'Ultra Milk Susu UHT', 'qty': 1, 'price': 9500, 'image': 'https://via.placeholder.com/60x60/FFD700/FFFFFF?text=MILK'},
        ],
      },
      {
        'id': 'ORD-2024003',
        'date': '13 Des 2024',
        'items': 2,
        'total': 75000.0,
        'status': 'Dikirim',
        'image': 'https://via.placeholder.com/80x80/228B22/FFFFFF?text=ORDER+3',
        'itemsList': [
          {'name': 'Tehbotol Sosro', 'qty': 1, 'price': 4900, 'image': 'https://via.placeholder.com/60x60/8B4513/FFFFFF?text=TEH'},
          {'name': 'Roti Tawar', 'qty': 1, 'price': 18000, 'image': 'https://via.placeholder.com/60x60/DEB887/FFFFFF?text=ROTI'},
        ],
      },
      {
        'id': 'ORD-2024004',
        'date': '12 Des 2024',
        'items': 4,
        'total': 120000.0,
        'status': 'Selesai',
        'image': 'https://via.placeholder.com/80x80/800080/FFFFFF?text=ORDER+4',
        'itemsList': [
          {'name': 'Aqua Air Mineral', 'qty': 2, 'price': 5000, 'image': 'https://via.placeholder.com/60x60/00FF00/FFFFFF?text=AQUA'},
          {'name': 'Ultra Milk Susu UHT', 'qty': 1, 'price': 9500, 'image': 'https://via.placeholder.com/60x60/FFD700/FFFFFF?text=MILK'},
          {'name': 'Roti Tawar', 'qty': 1, 'price': 18000, 'image': 'https://via.placeholder.com/60x60/DEB887/FFFFFF?text=ROTI'},
        ],
      },
    ];

    if (filter == 'Semua') {
      return allOrders;
    }
    return allOrders.where((order) => order['status'] == filter).toList();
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

  Widget _buildOrderCard(Map<String, dynamic> order) {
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
          _buildOrderHeader(order),
          // Items Summary
          _buildOrderSummary(order),
          // Order items detail
          _buildOrderItemsDetail(order['itemsList'] as List),
          // Footer
          _buildOrderFooter(),
        ],
      ),
    );
  }

  Widget _buildOrderHeader(Map<String, dynamic> order) {
    Color statusColor = order['status'] == 'Diproses' ? Colors.orange : 
                        order['status'] == 'Dikirim' ? Colors.blue : 
                        order['status'] == 'Selesai' ? Colors.green : Colors.blue;
    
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
            order['id'],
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
                Icon(
                  order['status'] == 'Diproses' ? Icons.hourglass_empty : 
                  order['status'] == 'Dikirim' ? Icons.local_shipping_outlined : 
                  order['status'] == 'Selesai' ? Icons.check_circle_outline : Icons.info_outline,
                  size: 12, 
                  color: statusColor,
                ),
                const SizedBox(width: 4),
                Text(
                  order['status'],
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

  Widget _buildOrderSummary(Map<String, dynamic> order) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  order['image'],
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 60,
                    height: 60,
                    color: Colors.grey.shade200,
                    child: Icon(Icons.image, color: Colors.grey.shade400),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${order['items']} item${order['items'] > 1 ? 's' : ''}',
                      style: TextStyle(
                        fontSize: 13,
                        color: const Color(AppConstants.textSecondaryValue),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      order['date'],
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
                    'Rp ${order['total'].toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}',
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

  Widget _buildOrderItemsDetail(List<dynamic> items) {
    final List<Widget> widgets = [];
    for (final item in items) {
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
                child: Image.network(
                  item['image'],
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 50,
                    height: 50,
                    color: Colors.grey.shade200,
                    child: Icon(Icons.image, color: Colors.grey.shade400),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['name'],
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
                      'Qty: ${item['qty']}',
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
                    'Rp ${item['price'].toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(AppConstants.textPrimaryValue),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'x${item['qty']}',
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

  Widget _buildOrderFooter() {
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