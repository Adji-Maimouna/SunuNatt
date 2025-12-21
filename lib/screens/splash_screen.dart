import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../config/router.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    // Attendre un court instant pour afficher le splash
    await Future.delayed(const Duration(milliseconds: 800));

    if (!mounted) return;

    try {
      // Vérifier si un utilisateur est enregistré localement
      final userId = await _apiService.getSavedUserId();
      print("SplashScreen - userId sauvegardé: $userId");

      if (userId != null) {
        // Utilisateur trouvé - Récupérer ses données
        final userData = await _apiService.getUserProfile(userId);
        print("SplashScreen - userData: $userData");

        if (userData != null && mounted) {
          // Rediriger vers l'écran de vérification du PIN
          Navigator.pushReplacementNamed(
            context,
            AppRouter.pinVerification,
            arguments: userData,
          );
          return;
        }
      }

      // Pas d'utilisateur connecté - Aller à la page de connexion
      if (mounted) {
        Navigator.pushReplacementNamed(context, AppRouter.login);
      }
    } catch (e) {
      print("SplashScreen - Erreur: $e");
      // En cas d'erreur, aller à la page de connexion
      if (mounted) {
        Navigator.pushReplacementNamed(context, AppRouter.login);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo
            Image.asset(
              'assets/logo.png',
              height: 150,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 150,
                  width: 150,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F8B4A).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet,
                    size: 80,
                    color: Color(0xFF0F8B4A),
                  ),
                );
              },
            ),
            const SizedBox(height: 30),

            // Nom de l'application
            const Text(
              'SunuNatt',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E3A8A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Votre tontine digitale',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 50),

            // Indicateur de chargement
            const CircularProgressIndicator(
              color: Color(0xFF0F8B4A),
              strokeWidth: 3,
            ),
          ],
        ),
      ),
    );
  }
}
