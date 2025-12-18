import 'package:flutter/material.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../screens/user_info.dart';

class AppRouter {
  // 🔵 Nom des routes en constantes
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home'; // Ecran de connexion par défaut
  static const String userInfo = '/user_info'; // Dashboard

  // 🟢 Configuration des routes
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case login:
      case home:
        return MaterialPageRoute(builder: (_) => const LoginScreen());

      case register:
        return MaterialPageRoute(builder: (_) => const RegisterScreen());

      case userInfo:
        return MaterialPageRoute(builder: (_) => const HomePage());

      // ❗ Route inconnue
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text(
                "Page inconnue : ${settings.name}",
                style: const TextStyle(fontSize: 18, color: Colors.red),
              ),
            ),
          ),
        );
    }
  }
}
