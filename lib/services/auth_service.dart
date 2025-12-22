import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // IMPORTANT: Static pour partager le verificationId entre toutes les instances
  static String? _verificationId;

  // ============================================
  // MODE DÉVELOPPEMENT
  // ============================================
  // Mettre à TRUE pour tester sans envoyer de vrais SMS
  // Le code OTP sera toujours "123456"
  // Mettre à FALSE en production !
  static const bool DEV_MODE = true;
  static const String DEV_CODE = "123456";

  // Utilisateur fictif pour le mode DEV
  static User? _devUser;

  // Stocker le numéro de téléphone réel saisi par l'utilisateur (même en DEV)
  static String? _userEnteredPhone;

  // Obtenir l'utilisateur actuel
  User? get currentUser => DEV_MODE ? _devUser : _auth.currentUser;

  // Stream pour écouter les changements d'authentification
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Normalise un numéro de téléphone sénégalais
  /// Accepte: 771234567, +221771234567, +221 77 123 45 67
  /// Retourne: +221771234567
  static String _normalizePhone(String phone) {
    // Enlever espaces, tirets, parenthèses
    String cleaned = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');

    // Enlever le + au début
    if (cleaned.startsWith('+')) {
      cleaned = cleaned.substring(1);
    }

    // Si commence par 221, enlever
    if (cleaned.startsWith('221')) {
      cleaned = cleaned.substring(3);
    }

    // Retourner au format standard +221XXXXXXXXX
    return '+221$cleaned';
  }

  // Envoyer le code OTP
  Future<bool> sendOTP({
    required String phoneNumber,
    required Function(String) onCodeSent,
    required Function(String) onError,
  }) async {
    print("=== AuthService.sendOTP ===");
    print("Numéro original: $phoneNumber");

    // MODE DÉVELOPPEMENT - Bypass Firebase
    if (DEV_MODE) {
      print("MODE DEV: Bypass Firebase");
      // Sauvegarder le numéro entré par l'utilisateur (normalisé)
      _userEnteredPhone = _normalizePhone(phoneNumber);
      print("Numéro sauvegardé: $_userEnteredPhone");

      await Future.delayed(const Duration(seconds: 1));
      onCodeSent('Code de test: $DEV_CODE');
      return true;
    }

    try {
      // Formater le numéro de téléphone au format international
      String formattedPhone = phoneNumber.trim();
      if (!formattedPhone.startsWith('+')) {
        // Ajouter le code pays du Sénégal si non présent
        formattedPhone = '+221$formattedPhone';
      }
      print("Numéro formaté: $formattedPhone");

      print("Appel Firebase verifyPhoneNumber...");
      await _auth.verifyPhoneNumber(
        phoneNumber: formattedPhone,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-vérification (sur Android)
          print("verificationCompleted: Auto-vérification Android");
          await _auth.signInWithCredential(credential);
        },
        verificationFailed: (FirebaseAuthException e) {
          print("verificationFailed: ${e.code} - ${e.message}");
          String errorMessage = 'Erreur lors de l\'envoi du code';
          if (e.code == 'invalid-phone-number') {
            errorMessage = 'Le numéro de téléphone est invalide';
          } else if (e.code == 'too-many-requests') {
            errorMessage = 'Trop de tentatives. Réessayez plus tard';
          } else if (e.code == 'quota-exceeded') {
            errorMessage = 'Quota SMS dépassé. Activez la facturation Firebase';
          } else if (e.code == 'app-not-authorized') {
            errorMessage =
                'Application non autorisée. Vérifiez SHA-1/SHA-256 dans Firebase';
          }
          onError('$errorMessage\nCode: ${e.code}\nMessage: ${e.message}');
        },
        codeSent: (String verificationId, int? resendToken) {
          print("codeSent: verificationId = $verificationId");
          _verificationId = verificationId;
          onCodeSent('Code envoyé avec succès');
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          print("codeAutoRetrievalTimeout: $verificationId");
          _verificationId = verificationId;
        },
      );
      print("verifyPhoneNumber appelé avec succès");
      return true;
    } catch (e) {
      print("Exception sendOTP: $e");
      onError('Erreur: ${e.toString()}');
      return false;
    }
  }

  // Vérifier le code OTP
  Future<UserCredential?> verifyOTP({
    required String smsCode,
    required Function(String) onError,
  }) async {
    // MODE DÉVELOPPEMENT - Bypass Firebase complètement
    if (DEV_MODE) {
      if (smsCode == DEV_CODE) {
        // Créer un UserCredential fictif
        try {
          // Essayer d'abord la connexion anonyme
          final userCred = await _auth.signInAnonymously();
          _devUser = userCred.user;
          return userCred;
        } catch (e) {
          // Si l'authentification anonyme n'est pas activée,
          // créer un utilisateur fictif manuellement
          print('Anonymous auth not enabled, using mock user');

          // Retourner null mais définir un utilisateur fictif
          // L'app continuera à fonctionner avec currentUser
          return null;
        }
      } else {
        onError('Code incorrect. Utilisez: $DEV_CODE');
        return null;
      }
    }

    try {
      if (_verificationId == null) {
        onError('Erreur: Aucun code de vérification');
        return null;
      }

      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: smsCode,
      );

      UserCredential userCredential = await _auth.signInWithCredential(
        credential,
      );
      return userCredential;
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Code incorrect';
      if (e.code == 'invalid-verification-code') {
        errorMessage = 'Le code saisi est incorrect';
      } else if (e.code == 'session-expired') {
        errorMessage = 'Le code a expiré. Demandez un nouveau code';
      }
      onError('$errorMessage\nCode: ${e.code}');
      return null;
    } catch (e) {
      onError('Erreur: ${e.toString()}');
      return null;
    }
  }

  // Déconnexion
  Future<void> signOut() async {
    _devUser = null;
    await _auth.signOut();
  }

  // Inscription avec Email/Mot de passe
  Future<UserCredential?> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required Function(String) onError,
  }) async {
    if (DEV_MODE) {
      await Future.delayed(const Duration(seconds: 1));
      // Mock user creation
      return null; // En mode DEV, on simule juste le succès via le retour null ou on pourrait mocker UserCredential
    }

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential;
    } on FirebaseAuthException catch (e) {
      String message = 'Erreur d\'inscription';
      if (e.code == 'weak-password') {
        message = 'Le mot de passe est trop faible.';
      } else if (e.code == 'email-already-in-use') {
        message = 'Un compte existe déjà avec cet email.';
      } else if (e.code == 'invalid-email') {
        message = 'L\'adresse email est invalide.';
      }
      onError(message);
      return null;
    } catch (e) {
      onError(e.toString());
      return null;
    }
  }

  // Connexion avec Email/Mot de passe
  Future<UserCredential?> signInWithEmailAndPassword({
    required String email,
    required String password,
    required Function(String) onError,
  }) async {
    if (DEV_MODE) {
      await Future.delayed(const Duration(seconds: 1));
      if (password == "123456") {
        // Mock login success
        return null;
      } else {
        onError("Mot de passe incorrect (DEV: 123456)");
        return null;
      }
    }

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential;
    } on FirebaseAuthException catch (e) {
      String message = 'Erreur de connexion';
      if (e.code == 'user-not-found') {
        message = 'Aucun utilisateur trouvé pour cet email.';
      } else if (e.code == 'wrong-password') {
        message = 'Mot de passe incorrect.';
      } else if (e.code == 'invalid-email') {
        message = 'L\'adresse email est invalide.';
      } else if (e.code == 'user-disabled') {
        message = 'Ce compte a été désactivé.';
      }
      onError(message);
      return null;
    } catch (e) {
      onError(e.toString());
      return null;
    }
  }

  // Obtenir le token Firebase pour l'API
  Future<String?> getIdToken() async {
    if (DEV_MODE) {
      // En mode DEV, générer un UID unique basé sur le timestamp
      // pour que chaque inscription crée un nouvel utilisateur
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final uniqueUid = _devUser?.uid ?? "dev_user_$timestamp";

      // Utiliser le numéro réel entré par l'utilisateur, sinon générer un unique
      final phoneToUse = _userEnteredPhone ??
          "+22177${timestamp.toString().substring(timestamp.toString().length - 7)}";

      final devData = {
        "uid": uniqueUid,
        "phone_number": phoneToUse,
        "name": "Dev User",
        "email": "dev@example.com",
      };
      return base64.encode(utf8.encode(json.encode(devData)));
    }

    User? user = _auth.currentUser;
    print("AuthService.getIdToken - User: ${user?.uid}");
    if (user != null) {
      return await user.getIdToken();
    }
    return null;
  }
}
