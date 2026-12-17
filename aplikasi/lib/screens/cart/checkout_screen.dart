// lib/screens/cart/checkout_screen.dart
import 'package:flutter/material.dart';

import '../../services/local_history_service.dart';
import '../pesanan/pesanan_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final OrderList items;
  final double subtotal;
  final Future<void> Function()? onOrderCompleted;

  const CheckoutScreen({
    super.key,
    required this.items,
    required this.subtotal,
    this.onOrderCompleted,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  static const Color _alfaRed = Color(0xFFD00B1C);
  static const Color _alfaBlue = Color(0xFF1565C0);
  static const Color _bgGrey = Color(0xFFF5F5F5);
  static const Color _textDark = Color(0xFF212121);
  static const Color _textMuted = Color(0xFF757575);

  static const List<String> _stores = [
    'Alfamart Way Halim',
    'Alfamart Antasari',
    'Alfamart Kedaton',
  ];

  static const List<String> _paymentMethods = [
    'COD (Bayar di Tempat)',
    'Transfer Bank (Virtual Account)',
    'E-Wallet (GoPay / OVO / DANA)',
    'QRIS',
  ];

  final LocalHistoryService _historyService = LocalHistoryService();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  String _deliveryType = 'Dikirim ke Alamat';
  String _selectedStore = _stores.first;
  String _paymentMethod = _paymentMethods.first;
  bool _isSubmitting = false;

  double get _shippingFee {
    if (_deliveryType != 'Dikirim ke Alamat') return 0.0;
    return widget.subtotal >= 100000 ? 0.0 : 10000.0;
  }

  double get _totalPayment => widget.subtotal + _shippingFee;

  @override
  void dispose() {
    _addressController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _formatCurrency(double amount) {
    return amount
        .toStringAsFixed(0)
        .replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
        );
  }

  String _formatOrderDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final day = dt.day.toString().padLeft(2, '0');
    final month = months[dt.month - 1];
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day $month ${dt.year} - $hour:$minute WIB';
  }

  String _generateOrderCode(String prefix, DateTime now) {
    final yy = (now.year % 100).toString().padLeft(2, '0');
    final mm = now.month.toString().padLeft(2, '0');
    final dd = now.day.toString().padLeft(2, '0');
    final suffix = ((now.millisecondsSinceEpoch % 9000) + 1000).toString();
    return '$prefix-$yy$mm$dd-$suffix';
  }

  Future<void> _submitOrder() async {
    if (_isSubmitting) return;

    if (widget.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Keranjang masih kosong.'),
          backgroundColor: _alfaRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final addressText = _addressController.text.trim();
    if (_deliveryType == 'Dikirim ke Alamat' && addressText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi alamat pengiriman terlebih dahulu.'),
          backgroundColor: _alfaRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final now = DateTime.now();
    final isStore = _deliveryType == 'Ambil di Toko';
    final channel = isStore ? 'store' : 'app';
    final orderId = _generateOrderCode(isStore ? 'T' : 'O', now);
    final totalQty = widget.items.fold<int>(
      0,
      (sum, el) => sum + (int.tryParse((el['qty'] ?? 1).toString()) ?? 1),
    );
    final firstItem = widget.items.first;

    final OrderMap newOrder = {
      'id': orderId,
      'channel': channel,
      'date': _formatOrderDate(now),
      'createdAtIso': now.toIso8601String(),
      'deliveryType': _deliveryType,
      'shipmentText': isStore ? _selectedStore : '1 Pengiriman',
      'status': 'Diproses',
      'mainProduct': (firstItem['name'] ?? 'Produk Belanja').toString(),
      'productCount': totalQty > 0 ? totalQty : 1,
      'image': (firstItem['image'] ?? '').toString(),
      'subtotal': widget.subtotal,
      'shippingFee': _shippingFee,
      'total': _totalPayment,
      'paymentMethod': _paymentMethod,
      'address': isStore ? _selectedStore : addressText,
      'note': _noteController.text.trim(),
      'source': 'local',
      'itemsList': widget.items,
    };

    String? clearWarning;
    try {
      await _historyService.saveOrder(newOrder);

      if (widget.onOrderCompleted != null) {
        try {
          await widget.onOrderCompleted!();
        } catch (e) {
          clearWarning =
              'Pesanan tersimpan di Riwayat, namun keranjang belum berhasil dikosongkan: ${e.toString().replaceFirst('Exception: ', '')}';
        }
      }

      if (!mounted) return;
      await _showSuccessDialog(newOrder, clearWarning);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal memproses pesanan: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
          backgroundColor: _alfaRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _showSuccessDialog(OrderMap order, String? clearWarning) async {
    final navigator = Navigator.of(context);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Color(0xFF2E7D32), size: 28),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Pesanan Berhasil',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: _textDark,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _summaryLine('No. Pesanan', order['id'].toString()),
              _summaryLine('Pengiriman', order['deliveryType'].toString()),
              _summaryLine('Pembayaran', order['paymentMethod'].toString()),
              _summaryLine(
                'Total Bayar',
                'Rp ${_formatCurrency(_totalPayment)}',
                isBold: true,
              ),
              const SizedBox(height: 8),
              Text(
                order['channel'] == 'store'
                    ? 'Tersimpan di tab Transaksi di Toko pada Riwayat Pesanan.'
                    : 'Tersimpan di tab Transaksi di Aplikasi pada Riwayat Pesanan.',
                style: const TextStyle(fontSize: 12, color: _textMuted),
              ),
              if (clearWarning != null) ...[
                const SizedBox(height: 8),
                Text(
                  clearWarning,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFEF6C00),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                navigator.pop(true);
              },
              child: const Text('Tutup'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                navigator.pop(true);
                navigator.push(
                  MaterialPageRoute(builder: (_) => const PesananScreen()),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _alfaRed,
                foregroundColor: Colors.white,
              ),
              child: const Text('Lihat Pesanan'),
            ),
          ],
        );
      },
    );
  }

  Widget _summaryLine(String label, String value, {bool isBold = false}) {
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
              style: TextStyle(
                fontSize: 13,
                fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                color: isBold ? _alfaRed : _textDark,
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
          'Checkout',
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
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionCard(
              title: 'Metode Pengiriman',
              child: Column(
                children: [
                  _buildOptionTile(
                    title: 'Dikirim ke Alamat',
                    subtitle: widget.subtotal >= 100000
                        ? 'Gratis ongkir (belanja min. Rp 100.000)'
                        : 'Ongkir Rp 10.000 (gratis min. Rp 100.000)',
                    icon: Icons.delivery_dining,
                    isSelected: _deliveryType == 'Dikirim ke Alamat',
                    onTap: () =>
                        setState(() => _deliveryType = 'Dikirim ke Alamat'),
                  ),
                  const SizedBox(height: 8),
                  _buildOptionTile(
                    title: 'Ambil di Toko',
                    subtitle: 'Gratis biaya pengiriman',
                    icon: Icons.storefront_outlined,
                    isSelected: _deliveryType == 'Ambil di Toko',
                    onTap: () =>
                        setState(() => _deliveryType = 'Ambil di Toko'),
                  ),
                  const SizedBox(height: 12),
                  if (_deliveryType == 'Dikirim ke Alamat')
                    TextField(
                      controller: _addressController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Alamat Lengkap Pengiriman',
                        hintText: 'Contoh: Jl. Sultan Agung No. 12, Way Halim',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final store in _stores)
                          ChoiceChip(
                            label: Text(store),
                            selected: _selectedStore == store,
                            selectedColor: _alfaBlue.withValues(alpha: 0.14),
                            labelStyle: TextStyle(
                              fontSize: 12.5,
                              fontWeight: _selectedStore == store
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: _selectedStore == store
                                  ? _alfaBlue
                                  : _textDark,
                            ),
                            side: BorderSide(
                              color: _selectedStore == store
                                  ? _alfaBlue
                                  : Colors.grey.shade300,
                            ),
                            onSelected: (_) =>
                                setState(() => _selectedStore = store),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _sectionCard(
              title: 'Ringkasan Produk (${widget.items.length})',
              child: Column(
                children: [
                  for (final item in widget.items) _buildItemRow(item),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _sectionCard(
              title: 'Metode Pembayaran',
              child: Column(
                children: [
                  for (int i = 0; i < _paymentMethods.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _buildOptionTile(
                      title: _paymentMethods[i],
                      icon: Icons.payments_outlined,
                      isSelected: _paymentMethod == _paymentMethods[i],
                      onTap: () =>
                          setState(() => _paymentMethod = _paymentMethods[i]),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            _sectionCard(
              title: 'Catatan Pesanan (Opsional)',
              child: TextField(
                controller: _noteController,
                decoration: InputDecoration(
                  hintText: 'Contoh: Titip di pos satpam',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _sectionCard(
              title: 'Rincian Pembayaran',
              child: Column(
                children: [
                  _summaryLine(
                    'Subtotal Produk',
                    'Rp ${_formatCurrency(widget.subtotal)}',
                  ),
                  _summaryLine(
                    'Biaya Pengiriman',
                    _shippingFee == 0
                        ? 'Gratis'
                        : 'Rp ${_formatCurrency(_shippingFee)}',
                  ),
                  const Divider(height: 20),
                  _summaryLine(
                    'Total Pembayaran',
                    'Rp ${_formatCurrency(_totalPayment)}',
                    isBold: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Bayar',
                      style: TextStyle(fontSize: 12, color: _textMuted),
                    ),
                    Text(
                      'Rp ${_formatCurrency(_totalPayment)}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: _alfaRed,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submitOrder,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _alfaRed,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Buat Pesanan',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.bold,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _buildOptionTile({
    required String title,
    String? subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? _alfaBlue.withValues(alpha: 0.06)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? _alfaBlue : Colors.grey.shade300,
            width: isSelected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: isSelected ? _alfaBlue : _textMuted),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: isSelected ? _alfaBlue : _textDark,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 11.5, color: _textMuted),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 20,
              color: isSelected ? _alfaBlue : Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemRow(OrderMap item) {
    final name = (item['name'] ?? 'Produk Belanja').toString();
    final qty = int.tryParse((item['qty'] ?? 1).toString()) ?? 1;
    final price = double.tryParse((item['price'] ?? 0).toString()) ?? 0.0;
    final image = (item['image'] ?? '').toString();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: image.isNotEmpty
                  ? Image.network(
                      image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.shopping_bag_outlined,
                        color: _alfaRed,
                        size: 22,
                      ),
                    )
                  : const Icon(
                      Icons.shopping_bag_outlined,
                      color: _alfaRed,
                      size: 22,
                    ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _textDark,
                  ),
                ),
                Text(
                  '$qty x Rp ${_formatCurrency(price)}',
                  style: const TextStyle(fontSize: 12, color: _textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Rp ${_formatCurrency(price * qty)}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: _textDark,
            ),
          ),
        ],
      ),
    );
  }
}
