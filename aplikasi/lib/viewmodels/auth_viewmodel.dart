import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../models/user.dart';

class AuthViewModel extends ChangeNotifier {
  final ApiService _apiService;
 
  AuthViewModel({ApiService? apiService}) : _apiService = apiService ?? ApiService();
 
  User? _user;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isLoggedIn = false;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _isLoggedIn;

  Future<void> initialize() async {
    await _apiService.initialize();
    _isLoggedIn = _apiService.token != null;
    
    if (_isLoggedIn) {
      try {
        _user = await _apiService.getProfile();
      } on ApiException catch (e) {
        // Hanya keluar kalau token memang ditolak server
        if (e.statusCode == 401) await logout();
      } catch (_) {
        // error jaringan: tetap anggap login
      }
    }
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _apiService.login(email, password);
      _isLoggedIn = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _apiService.register(
        name: name,
        email: email,
        phone: phone,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      _isLoggedIn = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _apiService.logout();
    _user = null;
    _isLoggedIn = false;
    notifyListeners();
  }

  Future<void> refreshProfile() async {
    if (!_isLoggedIn) return;
    try {
      _user = await _apiService.getProfile();
      notifyListeners();
    } catch (e) {
      // Ignore - keep current user
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> updateProfile(Map<String, dynamic> profileData) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _apiService.updateProfile(profileData);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }
}