// lib/viewmodels/cart_viewmodel.dart
import 'package:flutter/foundation.dart';

import '../models/cart.dart';
import '../services/api_service.dart';

class CartViewModel extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  Cart? _cart;
  bool _isLoading = false;
  String? _errorMessage;

  Cart? get cart => _cart;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get totalItems => _cart?.totalItems ?? 0;
  double get totalPrice => _cart?.totalPrice ?? 0.0;

  Future<void> _ensureApiReady() async {
    await _apiService.initialize();
  }

  Future<void> loadCart() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _ensureApiReady();
      _cart = await _apiService.getCart();
      debugPrint(
        'loadCart OK | items=${_cart?.items.length} | totalItems=${_cart?.totalItems}',
      );
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('loadCart ERROR | $_errorMessage');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addToCart(int productId, int quantity) async {
    if (productId <= 0 || quantity <= 0) {
      _errorMessage =
          'ID produk atau jumlah tidak valid (id=$productId, qty=$quantity).';
      debugPrint('addToCart INVALID | $_errorMessage');
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _ensureApiReady();
      final Cart? result = await _apiService.addToCart(productId, quantity);
      debugPrint(
        'addToCart RAW | items=${result?.items.length} | totalItems=${result?.totalItems}',
      );

      if (result == null || result.items.isEmpty) {
        _cart = await _apiService.getCart();
      } else {
        _cart = result;
      }

      debugPrint(
        'addToCart FINAL | items=${_cart?.items.length} | totalItems=${_cart?.totalItems}',
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('addToCart ERROR | $_errorMessage');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateCartItem(int itemId, int quantity) async {
    if (quantity <= 0) {
      return removeCartItem(itemId);
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _ensureApiReady();
      final Cart? result = await _apiService.updateCartItem(itemId, quantity);
      if (result == null || result.items.isEmpty) {
        _cart = await _apiService.getCart();
      } else {
        _cart = result;
      }
      debugPrint(
        'updateCartItem OK | items=${_cart?.items.length} | totalItems=${_cart?.totalItems}',
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('updateCartItem ERROR | $_errorMessage');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> removeCartItem(int itemId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _ensureApiReady();
      final success = await _apiService.removeCartItem(itemId);
      if (success) {
        _cart = await _apiService.getCart();
      }
      return success;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('removeCartItem ERROR | $_errorMessage');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> clearCart() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _ensureApiReady();
      final success = await _apiService.clearCart();
      if (success) {
        _cart = Cart(items: [], totalItems: 0, totalPrice: 0.0);
      }
      return success;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('clearCart ERROR | $_errorMessage');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void clearCartData() {
    _cart = null;
    _errorMessage = null;
    notifyListeners();
  }
}
