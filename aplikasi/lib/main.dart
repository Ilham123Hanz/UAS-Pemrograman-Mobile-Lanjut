import 'package:flutter/material.dart';
import 'core/app_colors.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
  return MaterialApp(
  title: 'Alfagift Clone',
  debugShowCheckedModeBanner: false,
  theme: ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: alfaRed),
    useMaterial3: true,
    scaffoldBackgroundColor: Colors.white,
  ),
  initialRoute: '/',
  routes: {
    '/': (_) => const SplashScreen(),
    '/login': (_) => const LoginScreen(),
  },
  // Sementara: dipakai kalau route '/profile' belum ada (profile belum di-merge)
  onUnknownRoute: (settings) => MaterialPageRoute(
    builder: (_) => const Scaffold(
      body: Center(child: Text('Login berhasil (profile belum digabung)')),
    ),
  ),
);
  }
}