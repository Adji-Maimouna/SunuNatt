import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../providers/user_provider.dart';
import '../config/router.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers - initialisés dans initState
  late final TextEditingController _phoneController;
  late final TextEditingController _otpController;
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _pinController;

  final AuthService _authService = AuthService();
  final ApiService _apiService = ApiService();

  // State
  int _currentStep = 0; // 0: Phone, 1: OTP, 2: Profile & PIN
  bool _isLoading = false;
  bool _obscurePin = true;
  bool _isDisposed = false;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController();
    _otpController = TextEditingController();
    _firstNameController = TextEditingController();
    _lastNameController = TextEditingController();
    _emailController = TextEditingController();
    _pinController = TextEditingController();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _phoneController.dispose();
    _otpController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  void _safeSetState(VoidCallback fn) {
    if (!_isDisposed && mounted) {
      setState(fn);
    }
  }

  // Etape 1: Envoyer OTP
  Future<void> _sendOTP() async {
    if (_isDisposed) return;

    final phone = _phoneController.text;
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez entrer un numéro de téléphone")),
      );
      return;
    }

    _safeSetState(() => _isLoading = true);

    await _authService.sendOTP(
      phoneNumber: phone,
      onCodeSent: (verificationId) {
        _safeSetState(() {
          _isLoading = false;
          _currentStep = 1;
        });
        if (!_isDisposed && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Code envoyé par SMS")),
          );
        }
      },
      onError: (error) {
        _safeSetState(() => _isLoading = false);
        if (!_isDisposed && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error), backgroundColor: Colors.red),
          );
        }
      },
    );
  }

  // Etape 2: Vérifier OTP
  Future<void> _verifyOTP() async {
    if (_isDisposed) return;

    final otpCode = _otpController.text;
    if (otpCode.length != 6) {
      return;
    }

    _safeSetState(() => _isLoading = true);

    final userCredential = await _authService.verifyOTP(
      smsCode: otpCode,
      onError: (error) {
        _safeSetState(() => _isLoading = false);
        if (!_isDisposed && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error), backgroundColor: Colors.red),
          );
        }
      },
    );

    if (!_isDisposed && mounted) {
      _safeSetState(() => _isLoading = false);

      // En mode dev, si verifyOTP retourne null (pas d'auth anonyme),
      // on vérifie manuellement le code pour permettre de continuer
      bool isDevBypass =
          AuthService.DEV_MODE && otpCode == AuthService.DEV_CODE;

      if (userCredential != null || isDevBypass) {
        _safeSetState(() => _currentStep = 2);
      }
    }
  }

  // Etape 3: Finaliser Inscription (Profil + PIN)
  Future<void> _finalizeRegistration() async {
    if (_isDisposed) return;

    if (!_formKey.currentState!.validate()) return;

    final pin = _pinController.text;
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final email = _emailController.text.trim();

    if (pin.length != 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Le PIN doit contenir 4 chiffres")),
      );
      return;
    }

    _safeSetState(() => _isLoading = true);

    try {
      print("=== DÉBUT FINALISATION INSCRIPTION ===");

      // 1. Créer l'utilisateur en base via le token Firebase actuel
      print("1. Vérification du token Firebase...");
      final userData = await _apiService.verifyFirebaseToken();
      print("   Résultat userData: $userData");

      if (_isDisposed) return;

      if (userData == null) {
        throw Exception(
            "Impossible de vérifier le token Firebase. Vérifiez votre connexion au backend.");
      }

      print("2. Mise à jour du profil...");
      // 2. Mettre à jour le profil (Nom, Email optionnel)
      final fullName = '$firstName $lastName';
      print("   Nom complet: $fullName");

      await _apiService.updateUserProfile(
        userId: userData['id'],
        name: fullName,
        email: email.isNotEmpty ? email : null,
      );

      if (_isDisposed) return;
      print("   Profil mis à jour avec succès");

      // 3. Définir le PIN
      print("3. Définition du PIN...");
      print("   User ID: ${userData['id']}");
      print("   PIN length: ${pin.length}");

      final pinSuccess = await _apiService.setPin(userData['id'], pin);
      print("   Résultat setPin: $pinSuccess");

      if (_isDisposed) return;

      if (!pinSuccess) {
        throw Exception(
            "Erreur lors de la définition du PIN. Vérifiez les logs du backend.");
      }

      print("4. Rechargement du profil mis à jour...");
      // Recharger le profil depuis le backend pour avoir le vrai nom
      final updatedUserData = await _apiService.getUserProfile(userData['id']);

      if (_isDisposed) return;

      if (updatedUserData == null) {
        throw Exception("Erreur lors du rechargement du profil");
      }

      print("   Profil rechargé: ${updatedUserData['name']}");

      print("5. Navigation vers l'accueil...");
      // 5. Mettre à jour le Provider et Naviguer
      if (!_isDisposed && mounted) {
        final userProvider = Provider.of<UserProvider>(context, listen: false);
        userProvider.setUser(_authService.currentUser); // User Firebase
        userProvider
            .setUserData(updatedUserData); // Utiliser les données mises à jour

        Navigator.pushNamedAndRemoveUntil(
            context, AppRouter.home, (route) => false);
      }

      print("=== FIN INSCRIPTION RÉUSSIE ===");
    } catch (e) {
      print("!!! ERREUR FINALISATION: $e");
      if (!_isDisposed && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text("Erreur: ${e.toString().replaceAll('Exception: ', '')}"),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      _safeSetState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            if (_currentStep > 0) {
              setState(() => _currentStep--);
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: Text(
          _currentStep == 0
              ? "Numéro de téléphone"
              : _currentStep == 1
                  ? "Vérification"
                  : "Profil & PIN",
          style: const TextStyle(color: Colors.black),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              Image.asset('assets/logo copy.png', height: 80),
              const SizedBox(height: 30),
              if (_currentStep == 0) _buildPhoneStep(),
              if (_currentStep == 1) _buildOtpStep(),
              if (_currentStep == 2) _buildProfileStep(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneStep() {
    return Column(
      children: [
        const Text(
          "Entrez votre numéro pour continuer",
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
        const SizedBox(height: 20),
        TextFormField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: 'Numéro de téléphone',
            prefixIcon: const Icon(Icons.phone),
            prefixText: "+221 ",
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 30),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _sendOTP,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F8B4A),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: _isLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text("Envoyer le code",
                    style: TextStyle(fontSize: 16, color: Colors.white)),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpStep() {
    return Column(
      children: [
        Text(
          "Code envoyé au +221 ${_phoneController.text}",
          style: const TextStyle(fontSize: 16, color: Colors.grey),
        ),
        const SizedBox(height: 30),
        PinCodeTextField(
          appContext: context,
          length: 6,
          controller: _otpController,
          onChanged: (value) {},
          onCompleted: (value) => _verifyOTP(),
          pinTheme: PinTheme(
            shape: PinCodeFieldShape.box,
            borderRadius: BorderRadius.circular(12),
            fieldHeight: 50,
            fieldWidth: 40,
            activeFillColor: Colors.white,
            selectedColor: const Color(0xFF0F8B4A),
            inactiveColor: Colors.grey.shade300,
          ),
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 30),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _verifyOTP,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F8B4A),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: _isLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text("Vérifier",
                    style: TextStyle(fontSize: 16, color: Colors.white)),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileStep() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _firstNameController,
                  decoration: InputDecoration(
                    labelText: 'Prénom',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (v) => v!.isEmpty ? 'Requis' : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _lastNameController,
                  decoration: InputDecoration(
                    labelText: 'Nom',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (v) => v!.isEmpty ? 'Requis' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: 'Email (Optionnel)',
              prefixIcon: const Icon(Icons.email_outlined),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _pinController,
            keyboardType: TextInputType.number,
            obscureText: _obscurePin,
            maxLength: 4,
            decoration: InputDecoration(
              labelText: 'Créer un code PIN (4 chiffres)',
              prefixIcon: const Icon(Icons.lock),
              suffixIcon: IconButton(
                icon:
                    Icon(_obscurePin ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _obscurePin = !_obscurePin),
              ),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            validator: (v) => v!.length != 4 ? '4 chiffres requis' : null,
          ),
          const SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _finalizeRegistration,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F8B4A),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: _isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("Terminer",
                      style: TextStyle(fontSize: 16, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}
