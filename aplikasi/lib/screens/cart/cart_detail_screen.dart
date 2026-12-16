// lib/screens/cart/cart_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/cart_viewmodel.dart';
import '../../models/cart.dart';
import '../../constants/app_constants.dart';
import '../../widgets/custom_button.dart';

class CartDetailScreen extends StatelessWidget {
  const CartDetailScreen({super.key});

  String formatCurrency(double amount) {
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
        title: const Text('Checkout'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(AppConstants.textPrimaryValue),
      ),
      body: Consumer<CartViewModel>(
        builder: (context, cartVM, child) {
          if (cartVM.cart == null || cartVM.cart!.items.isEmpty) {
            return _buildEmptyCart(context);
          }

          final subtotal = cartVM.totalPrice;
          final shipping = subtotal > 200000 ? 0 : 15000;
          final total = subtotal + shipping;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildSectionTitle('Alamat Pengiriman'),
                    const SizedBox(height: 12),
                    _buildAddressCard(context),
                    const SizedBox(height: 24),
                    _buildSectionTitle('Metode Pembayaran'),
                    const SizedBox(height: 12),
                    _buildPaymentMethods(context),
                    const SizedBox(height: 24),
                    _buildSectionTitle('Detail Pesanan (${cartVM.totalItems} item)'),
                    const SizedBox(height: 12),
                    ...cartVM.cart!.items.map((item) => _buildOrderItem(item)).toList(),
                    const SizedBox(height: 24),
                    _buildPriceSummary(context, subtotal, shipping, total),
                  ],
                ),
              ),
              _buildBottomBar(context, total),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyCart(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_cart_outlined, size: 100, color: Colors.grey.shade300),
            const SizedBox(height: 24),
            Text('Keranjang Kosong', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(AppConstants.textSecondaryValue))),
            const SizedBox(height: 8),
            Text('Belum ada produk di keranjang.\nYuk mulai belanja!', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: Colors.grey.shade500)),
            const SizedBox(height: 32),
            CustomButton(text: 'Mulai Belanja', onPressed: () => Navigator.pop(context), width: 200),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(AppConstants.textPrimaryValue)));
  }

  Widget _buildAddressCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Budi Santoso', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: const Color(AppConstants.textPrimaryValue))),
                const SizedBox(height: 4),
                Text('0812-3456-7890', style: TextStyle(fontSize: 13, color: const Color(AppConstants.textSecondaryValue))),
                const SizedBox(height: 4),
                Text('Jl. Sudirman No. 10, Bandar Lampung, Lampung 35111', style: TextStyle(fontSize: 13, color: const Color(AppConstants.textSecondaryValue))),
              ],
            ),
          ),
          TextButton(
            onPressed: () {},
            child: Text('Ubah', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(AppConstants.primaryColorValue))),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethods(BuildContext context) {
    final methods = [
      {'icon': Icons.account_balance_wallet_outlined, 'title': 'GoPay', 'subtitle': 'Saldo: Rp 500.000', 'color': Colors.blue},
      {'icon': Icons.credit_card_outlined, 'title': 'Kartu Kredit / Debit', 'subtitle': 'Visa, Mastercard, JCB', 'color': Colors.purple},
      {'icon': Icons.account_balance_outlined, 'title': 'Virtual Account', 'subtitle': 'BCA, Mandiri, BNI, BRI', 'color': Colors.orange},
      {'icon': Icons.money_outlined, 'title': 'COD (Bayar di Tempat)', 'subtitle': 'Tersedia untuk area tertentu', 'color': Colors.green},
    ];

    return Column(
      children: methods.map((method) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: ListTile(
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: (method['color'] as Color).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(method['icon'] as IconData, color: method['color'] as Color, size: 24),
            ),
            title: Text(
              method['title'] as String,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: const Color(AppConstants.textPrimaryValue)),
            ),
            subtitle: Text(
              method['subtitle'] as String,
              style: TextStyle(fontSize: 12, color: const Color(AppConstants.textSecondaryValue)),
            ),
            trailing: Icon(Icons.radio_button_checked, color: const Color(AppConstants.primaryColorValue)),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildOrderItem(CartItem item) {
    String formatCurrency(double amount) => amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.');
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: item.product.image != null && item.product.image!.isNotEmpty
                ? Image.network(item.product.image!, width: 60, height: 60, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(width: 60, height: 60, color: Colors.grey.shade200, child: Icon(Icons.image, color: Colors.grey.shade400)))
                : Container(width: 60, height: 60, color: Colors.grey.shade200, child: Icon(Icons.inventory_2, color: Colors.grey.shade400)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.product.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(AppConstants.textPrimaryValue)), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text('Rp ${formatCurrency(item.product.price)} x ${item.quantity}', style: TextStyle(fontSize: 13, color: const Color(AppConstants.textSecondaryValue))),
              ],
            ),
          ),
          Text('Rp ${formatCurrency(item.subtotal)}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(AppConstants.textPrimaryValue))),
        ],
      ),
    );
  }

  Widget _buildPriceSummary(BuildContext context, double subtotal, int shipping, double total) {
    String formatCurrency(double amount) => amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          _summaryRow('Subtotal', formatCurrency(subtotal)),
          if (shipping > 0) ...[
            const SizedBox(height: 8),
            _summaryRow('Ongkir', formatCurrency(shipping.toDouble())),
            const SizedBox(height: 8),
            _summaryRow('Diskon Ongkir', '-${formatCurrency(shipping.toDouble())}', isDiscount: true),
          ] else ...[
            const SizedBox(height: 8),
            _summaryRow('Ongkir', 'GRATIS', isFree: true),
          ],
          const SizedBox(height: 16),
          Container(height: 1, color: Colors.grey.shade200),
          const SizedBox(height: 16),
          _summaryRow('Total', formatCurrency(total), isTotal: true),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool isTotal = false, bool isDiscount = false, bool isFree = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: isTotal ? 16 : 14, fontWeight: isTotal ? FontWeight.bold : FontWeight.normal, color: isTotal ? const Color(AppConstants.textPrimaryValue) : const Color(AppConstants.textSecondaryValue))),
        Text(value, style: TextStyle(fontSize: isTotal ? 18 : 14, fontWeight: isTotal ? FontWeight.bold : FontWeight.w600, color: isTotal ? const Color(AppConstants.primaryColorValue) : isDiscount ? const Color(AppConstants.successColorValue) : isFree ? const Color(AppConstants.successColorValue) : const Color(AppConstants.textPrimaryValue))),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context, double total) {
    String formatCurrency(double amount) => amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -5))],
      ),
      child: SafeArea(
        child: CustomButton(
          text: 'Bayar Sekarang - Rp ${formatCurrency(total)}',
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Fitur pembayaran akan segera hadir'))),
          width: double.infinity,
        ),
      ),
    );
  }
}