// lib/viewmodels/cart_viewmodel.dart
import 'dart:developer';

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
      log('loadCart OK | items=${_cart?.items.length} | totalItems=${_cart?.totalItems}');
    } on ApiException catch (e) {
      _errorMessage = e.message;
      log('loadCart ERROR | ${e.message} | status=${e.statusCode}');
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      log('loadCart ERROR | $_errorMessage');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addToCart(int productId, int quantity) async {
    if (productId <= 0 || quantity <= 0) {
      _errorMessage = 'ID produk atau jumlah tidak valid (id=$productId, qty=$quantity).';
      log('addToCart INVALID | $_errorMessage');
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _ensureApiReady();
      final Cart? result = await _apiService.addToCart(productId, quantity);
      log('addToCart RAW | items=${result?.items.length} | totalItems=${result?.totalItems}');

      if (result == null || result.items.isEmpty) {
        _cart = await _apiService.getCart();
      } else {
        _cart = result;
      }

      log('addToCart FINAL | items=${_cart?.items.length} | totalItems=${_cart?.totalItems}');
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      log('addToCart ERROR | ${e.message} | status=${e.statusCode}');
      return false;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      log('addToCart ERROR | $_errorMessage');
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
      log('updateCartItem OK | items=${_cart?.items.length} | totalItems=${_cart?.totalItems}');
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      log('updateCartItem ERROR | ${e.message} | status=${e.statusCode}');
      return false;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      log('updateCartItem ERROR | $_errorMessage');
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
    } on ApiException catch (e) {
      _errorMessage = e.message;
      log('removeCartItem ERROR | ${e.message} | status=${e.statusCode}');
      return false;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      log('removeCartItem ERROR | $_errorMessage');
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
    } on ApiException catch (e) {
      _errorMessage = e.message;
      log('clearCart ERROR | ${e.message} | status=${e.statusCode}');
      return false;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      log('clearCart ERROR | $_errorMessage');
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