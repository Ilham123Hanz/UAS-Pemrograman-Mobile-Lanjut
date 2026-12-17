// lib/screens/cart/cart_list_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/shipping.dart';
import '../../services/local_history_service.dart';
import '../../viewmodels/cart_viewmodel.dart';
import '../../models/cart.dart';
import '../../constants/app_constants.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/product_image.dart';
import 'checkout_screen.dart';

String _formatCurrency(double amount) {
  return amount.toStringAsFixed(0).replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (Match m) => '${m[1]}.',
  );
}

/// Harga satuan. Kalau product.price bernilai 0 (format API tidak terbaca),
/// dihitung dari subtotal / qty supaya tidak tampil Rp 0.
double _unitPriceOf(CartItem item) {
  if (item.product.price > 0) return item.product.price;
  return item.quantity > 0 ? item.subtotal / item.quantity : 0.0;
}

/// Mengubah item keranjang menjadi daftar item untuk CheckoutScreen.
OrderList _toOrderItems(List<CartItem> items) {
  return items.map((i) {
    return <String, dynamic>{
      'id': i.product.id,
      'name': i.product.name,
      'qty': i.quantity,
      'price': _unitPriceOf(i),
      'image': i.product.image ?? '',
    };
  }).toList();
}

class CartListScreen extends StatelessWidget {
  const CartListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(AppConstants.backgroundColorValue),
      appBar: AppBar(
        title: const Text('Keranjang Belanja'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(AppConstants.textPrimaryValue),
      ),
      body: Consumer<CartViewModel>(
        builder: (context, cartVM, child) {
          if (cartVM.isLoading && cartVM.cart == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (cartVM.cart == null || cartVM.cart!.items.isEmpty) {
            return _buildEmptyCart(context);
          }

          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: cartVM.cart!.items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = cartVM.cart!.items[index];
                    return _CartItemCard(
                      item: item,
                      onQuantityChanged: (qty) => cartVM.updateCartItem(item.id, qty),
                      onRemove: () => _showRemoveDialog(context, cartVM, item.id),
                    );
                  },
                ),
              ),
              _buildCartSummary(context, cartVM),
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
            Icon(
              Icons.shopping_cart_outlined,
              size: 100,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 24),
            Text(
              'Keranjang Kosong',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: const Color(AppConstants.textSecondaryValue),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Belum ada produk di keranjang.\nYuk mulai belanja!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade500,
              ),
            ),
            const SizedBox(height: 32),
            CustomButton(
              text: 'Mulai Belanja',
              onPressed: () {
                // Navigate to shopping tab
              },
              width: 200,
            ),
          ],
        ),
      ),
    );
  }

  void _openCheckout(BuildContext context, CartViewModel cartVM) {
    final cart = cartVM.cart;
    if (cart == null || cart.items.isEmpty) return;

    final orderItems = _toOrderItems(cart.items);
    // Id item keranjang disimpan dulu, karena cart.items bisa berubah setelah dipesan
    final cartItemIds = cart.items.map((i) => i.id).toList();
    final subtotal = cartVM.totalPrice;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutScreen(
          items: orderItems,
          subtotal: subtotal,
          onOrderCompleted: () async {
            for (final id in cartItemIds) {
              await cartVM.removeCartItem(id);
            }
          },
        ),
      ),
    );
  }

  Widget _buildCartSummary(BuildContext context, CartViewModel cartVM) {
    final subtotal = cartVM.totalPrice;
    final double shipping = shippingFeeFor(subtotal);
    final double total = subtotal + shipping;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        children: [
          _SummaryRow('Subtotal', _formatCurrency(subtotal)),
          const SizedBox(height: 8),
          if (shipping > 0)
            _SummaryRow('Ongkir', _formatCurrency(shipping))
          else
            _SummaryRow('Ongkir', 'GRATIS', isFree: true),
          const SizedBox(height: 16),
          Container(
            height: 1,
            color: Colors.grey.shade200,
          ),
          const SizedBox(height: 16),
          _SummaryRow('Total', _formatCurrency(total), isTotal: true),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () => _openCheckout(context, cartVM),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(AppConstants.primaryColorValue),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                'Lanjutkan ke Checkout (${cartVM.totalItems} item)',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _SummaryRow(String label, String value, {bool isTotal = false, bool isFree = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 16 : 14,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            color: isTotal
                ? const Color(AppConstants.textPrimaryValue)
                : const Color(AppConstants.textSecondaryValue),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isTotal ? 18 : 14,
            fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
            color: isTotal
                ? const Color(AppConstants.primaryColorValue)
                : isFree
                    ? const Color(AppConstants.successColorValue)
                    : const Color(AppConstants.textPrimaryValue),
          ),
        ),
      ],
    );
  }

  void _showRemoveDialog(BuildContext context, CartViewModel cartVM, int itemId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Item'),
        content: const Text('Apakah Anda yakin ingin menghapus item ini dari keranjang?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              cartVM.removeCartItem(itemId);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(AppConstants.errorColorValue),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  final CartItem item;
  final Function(int) onQuantityChanged;
  final VoidCallback onRemove;

  const _CartItemCard({
    required this.item,
    required this.onQuantityChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ProductImage(
              url: item.product.image,
              name: item.product.name,
              width: 80,
              height: 80,
              iconSize: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(AppConstants.textPrimaryValue),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                if (item.product.description.isNotEmpty)
                  Text(
                    item.product.description,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 8),
                Text(
                  'Rp ${_formatCurrency(_unitPriceOf(item))}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: const Color(AppConstants.primaryColorValue),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            children: [
              // Quantity controls
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: item.quantity > 1
                          ? () => onQuantityChanged(item.quantity - 1)
                          : null,
                      icon: const Icon(Icons.remove, size: 18),
                      padding: const EdgeInsets.all(8),
                      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    ),
                    Container(
                      constraints: const BoxConstraints(minWidth: 40),
                      alignment: Alignment.center,
                      child: Text(
                        '${item.quantity}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => onQuantityChanged(item.quantity + 1),
                      icon: const Icon(Icons.add, size: 18),
                      padding: const EdgeInsets.all(8),
                      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Rp ${_formatCurrency(item.subtotal)}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: const Color(AppConstants.textPrimaryValue),
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: onRemove,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(AppConstants.errorColorValue).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.delete_outline,
                        size: 14,
                        color: const Color(AppConstants.errorColorValue),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Hapus',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(AppConstants.errorColorValue),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
