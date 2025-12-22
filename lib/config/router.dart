import 'package:flutter/material.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';
import '../screens/otp_screen.dart';
import '../screens/user_info.dart';
import '../screens/splash_screen.dart';
import '../screens/pin_verification_screen.dart';
import '../screens/profile_screen.dart';

class AppRouter {
  // 🔵 Nom des routes en constantes
  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String otp = '/otp';
  static const String pinVerification = '/pin-verification';
  static const String home = '/home';
  static const String userInfo = '/user_info'; // Dashboard
  static const String profile = '/profile';

  // 🟢 Configuration des routes
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return MaterialPageRoute(builder: (_) => const SplashScreen());

      case login:
        return MaterialPageRoute(builder: (_) => const LoginScreen());

      case register:
        return MaterialPageRoute(builder: (_) => const RegisterScreen());

      case otp:
        return MaterialPageRoute(builder: (_) => const OTPScreen());

      case pinVerification:
        return MaterialPageRoute(
          builder: (_) => const PinVerificationScreen(),
          settings: settings, // Pour passer les arguments
        );

      case home:
      case userInfo:
        return MaterialPageRoute(builder: (_) => const UserInfoScreen());

      case profile:
        return MaterialPageRoute(builder: (_) => const ProfileScreen());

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
