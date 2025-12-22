import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../providers/user_provider.dart';
import '../config/router.dart';

class PinVerificationScreen extends StatefulWidget {
  const PinVerificationScreen({super.key});

  @override
  State<PinVerificationScreen> createState() => _PinVerificationScreenState();
}

class _PinVerificationScreenState extends State<PinVerificationScreen> {
  late final TextEditingController _pinController;
  final ApiService _apiService = ApiService();

  bool _isLoading = false;
  bool _obscurePin = true;
  String _errorMessage = '';
  bool _isDisposed = false;

  // Données utilisateur passées en argument
  Map<String, dynamic>? _userData;

  @override
  void initState() {
    super.initState();
    _pinController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Récupérer les arguments de la route
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map<String, dynamic>) {
      _userData = args;
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _pinController.dispose();
    super.dispose();
  }

  void _safeSetState(VoidCallback fn) {
    if (!_isDisposed && mounted) {
      setState(fn);
    }
  }

  Future<void> _verifyPin() async {
    if (_isDisposed) return;

    final pin = _pinController.text;
    if (pin.length != 4) {
      _safeSetState(() {
        _errorMessage = 'Veuillez entrer votre code PIN à 4 chiffres';
      });
      return;
    }

    _safeSetState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final userId = _userData?['id'];
      if (userId == null) {
        throw Exception("Utilisateur non trouvé");
      }

      final isValid = await _apiService.verifyPin(userId, pin);

      if (_isDisposed) return;

      if (isValid) {
        // PIN correct - Mettre à jour le provider et naviguer
        final userProvider = Provider.of<UserProvider>(context, listen: false);
        userProvider.setUserData(_userData!);

        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRouter.userInfo, // Page principale
          (route) => false,
        );
      } else {
        _safeSetState(() {
          _errorMessage = 'Code PIN incorrect';
          _isLoading = false;
        });
        _pinController.clear();
      }
    } catch (e) {
      _safeSetState(() {
        _errorMessage = 'Erreur: ${e.toString().replaceAll("Exception: ", "")}';
        _isLoading = false;
      });
    }
  }

  void _logout() async {
    await _apiService.logout();
    if (!_isDisposed && mounted) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRouter.login,
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userName = _userData?['name'] ?? 'Utilisateur';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 60),

              // Logo
              Image.asset('assets/logo.png', height: 100),
              const SizedBox(height: 30),

              // Message de bienvenue
              Text(
                'Bon retour, $userName !',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E3A8A),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Text(
                'Entrez votre code PIN pour continuer',
                style: TextStyle(fontSize: 16, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),

              // Champ PIN
              SizedBox(
                width: 200,
                child: TextField(
                  controller: _pinController,
                  keyboardType: TextInputType.number,
                  obscureText: _obscurePin,
                  maxLength: 4,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 12,
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '••••',
                    hintStyle: TextStyle(
                      color: Colors.grey.shade400,
                      letterSpacing: 12,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePin ? Icons.visibility : Icons.visibility_off,
                        color: Colors.grey,
                      ),
                      onPressed: () =>
                          _safeSetState(() => _obscurePin = !_obscurePin),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: Color(0xFF0F8B4A), width: 2),
                    ),
                  ),
                  onChanged: (value) {
                    if (value.length == 4) {
                      _verifyPin();
                    }
                    if (_errorMessage.isNotEmpty) {
                      _safeSetState(() => _errorMessage = '');
                    }
                  },
                ),
              ),

              // Message d'erreur
              if (_errorMessage.isNotEmpty) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline,
                          color: Colors.red.shade700, size: 20),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _errorMessage,
                          style: TextStyle(
                              color: Colors.red.shade700, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 30),

              // Bouton Vérifier
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _verifyPin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F8B4A),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Vérifier',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 20),

              // Lien de déconnexion
              TextButton(
                onPressed: _logout,
                child: const Text(
                  'Se connecter avec un autre compte',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
