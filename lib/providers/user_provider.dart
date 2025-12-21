import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserProvider extends ChangeNotifier {
  User? _user;
  Map<String, dynamic>? _userData;
  bool _isLoading = false;

  User? get user => _user;
  Map<String, dynamic>? get userData => _userData;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null || _userData != null;

  // Définir l'utilisateur Firebase
  void setUser(User? user) {
    _user = user;
    notifyListeners();
  }

  // Définir les données utilisateur depuis le backend
  void setUserData(Map<String, dynamic>? data) {
    _userData = data;
    notifyListeners();
  }

  // Définir l'état de chargement
  void setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Effacer les données utilisateur
  void clearUser() {
    _user = null;
    _userData = null;
    notifyListeners();
  }

  // Getters avec fallback (Priorité: Backend > Firebase > Défaut)
  String get displayName {
    if (_userData != null &&
        _userData!['name'] != null &&
        _userData!['name'].toString().isNotEmpty) {
      return _userData!['name'];
    }
    return _user?.displayName ??
        _user?.email?.split('@').first ??
        'Utilisateur';
  }

  String get email {
    if (_userData != null &&
        _userData!['email'] != null &&
        _userData!['email'].toString().isNotEmpty) {
      return _userData!['email'];
    }
    return _user?.email ?? '';
  }

  String get phoneNumber {
    if (_userData != null &&
        _userData!['phone_number'] != null &&
        _userData!['phone_number'].toString().isNotEmpty) {
      return _userData!['phone_number'];
    }
    return _user?.phoneNumber ?? '';
  }

  // Obtenir l'UID Firebase
  String? get uid => _user?.uid;

  // Obtenir l'ID MySQL si disponible
  int? get dbId => _userData != null ? _userData!['id'] : null;
}
