import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'utils/app_theme.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/cart_viewmodel.dart';
import 'views/profile_screen.dart';
import 'models/user.dart';

// DEV: Run this file directly to test Profile Screen only
// flutter run -t lib/main_profile.dart -d chrome

void main() {
  runApp(const ProfileDevApp());
}

class ProfileDevApp extends StatelessWidget {
  const ProfileDevApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthViewModel>(create: (_) => _MockAuthViewModel()),
        ChangeNotifierProvider(create: (_) => CartViewModel()),
      ],
      child: MaterialApp(
        title: 'Haidar Shop - Profile Dev',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const ProfileScreen(),
      ),
    );
  }
}

// Mock AuthViewModel for development
class _MockAuthViewModel extends AuthViewModel {
  _MockAuthViewModel() {
    // Initialize with mock user data
    WidgetsBinding.instance.addPostFrameCallback((_) {
      initialize();
    });
  }

  User? _mockUser;

  @override
  User? get user => _mockUser;

  @override
  bool get isLoggedIn => _mockUser != null;

  @override
  bool get isLoading => false;

  @override
  Future<void> initialize() async {
    _mockUser = User(
      id: 1,
      name: 'Haidar Ali',
      email: 'haidar@example.com',
      phone: '081234567890',
      role: 'customer',
      token: 'mock_token_123',
      profile: UserProfile(
        fullName: 'Haidar Ali',
        gender: 'male',
        birthDate: '1998-05-20',
        avatar: null,
        address: 'Jl. Sudirman No. 10',
        city: 'Bandar Lampung',
        province: 'Lampung',
        postalCode: '35111',
      ),
    );
    notifyListeners();
  }

  @override
  Future<void> refreshProfile() async {
    // Mock refresh - keep same data
  }

  @override
  Future<void> updateProfile(Map<String, dynamic> profileData) async {
    if (_mockUser != null) {
      _mockUser = User(
        id: _mockUser!.id,
        name: profileData['name'] ?? _mockUser!.name,
        email: _mockUser!.email,
        phone: profileData['phone'] ?? _mockUser!.phone,
        role: _mockUser!.role,
        token: _mockUser!.token,
        profile: _mockUser!.profile?.copyWith(
          fullName: profileData['full_name'] ?? _mockUser!.profile?.fullName,
          address: profileData['address'] ?? _mockUser!.profile?.address,
          city: profileData['city'] ?? _mockUser!.profile?.city,
          province: profileData['province'] ?? _mockUser!.profile?.province,
          postalCode: profileData['postal_code'] ?? _mockUser!.profile?.postalCode,
        ),
      );
      notifyListeners();
    }
  }

  @override
  Future<void> logout() async {
    _mockUser = null;
    notifyListeners();
  }
}