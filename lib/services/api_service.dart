import 'dart:convert';
import 'dart:io' show Platform;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';

class ApiService {
  // ============================================
  // CONFIGURATION DU BACKEND - À MODIFIER ICI
  // ============================================

  // Option 1: Émulateur Android → 10.0.2.2
  // Option 2: Téléphone réel sur même réseau WiFi → IP de votre PC (ex: 192.168.1.6)
  // Option 3: iOS Simulator / Web → localhost

  // Mettez l'IP de votre PC ici si vous testez sur un téléphone réel :
  static const String _pcIpAddress = '192.168.1.13';

  // Chemin vers le backend (doit correspondre à votre configuration XAMPP/WAMP)
  static const String _backendPath = '/sununatt_backend/api';

  // URL de base calculée automatiquement
  static String get baseUrl {
    try {
      if (Platform.isAndroid) {
        // Pour un téléphone réel, utilisez l'IP du PC
        // Pour l'émulateur, utilisez 10.0.2.2
        // Changez cette condition selon votre cas :
        final bool useRealDevice = false; // ← CHANGEZ EN false pour l'émulateur

        if (useRealDevice) {
          return 'http://$_pcIpAddress$_backendPath';
        } else {
          return 'http://10.0.2.2$_backendPath';
        }
      } else if (Platform.isIOS) {
        return 'http://localhost$_backendPath';
      }
    } catch (e) {
      // Web ou autre
    }
    return 'http://localhost$_backendPath';
  }

  final AuthService _authService = AuthService();

  // Obtenir les headers avec le token Firebase
  Future<Map<String, String>> _getHeaders() async {
    final token = await _authService.getIdToken();

    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // Vérifier le token Firebase et créer/mettre à jour l'utilisateur
  Future<Map<String, dynamic>?> verifyFirebaseToken() async {
    try {
      final token = await _authService.getIdToken();
      print("Token Firebase récupéré: ${token != null ? 'OUI' : 'NON'}");

      if (token == null) {
        throw Exception(
          "Impossible de récupérer le token Firebase (Utilisateur non connecté ?)",
        );
      }

      final user = _authService.currentUser;

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };

      // Envoyer le token ET les données explicites pour garantir l'injection
      final body = json.encode({
        'token': token,
        'uid': user?.uid,
        'email': user?.email,
        'name': user?.displayName,
        'phone_number': user?.phoneNumber,
      });

      final response = await http.post(
        Uri.parse('$baseUrl/auth.php/verify-token'),
        headers: headers,
        body: body,
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success']) {
        // Sauvegarder l'ID utilisateur localement
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('user_id', data['data']['id']);

        return data['data'];
      } else {
        throw Exception(
          data['message'] ?? 'Erreur lors de la vérification du token',
        );
      }
    } catch (e) {
      print('Erreur API verifyFirebaseToken: $e');
      return null;
    }
  }

  // Définir le PIN de l'utilisateur
  Future<bool> setPin(int userId, String pin) async {
    try {
      print("API setPin - userId: $userId, pin length: ${pin.length}");
      final headers = await _getHeaders();
      print("API setPin - Headers: $headers");

      final body = json.encode({'user_id': userId, 'pin': pin});
      print("API setPin - Body: $body");
      print("API setPin - URL: $baseUrl/auth.php/set-pin");

      final response = await http.post(
        Uri.parse('$baseUrl/auth.php/set-pin'),
        headers: headers,
        body: body,
      );

      print("API setPin - Status: ${response.statusCode}");
      print("API setPin - Response: ${response.body}");

      final data = json.decode(response.body);
      final success = response.statusCode == 200 && data['success'];
      print("API setPin - Success: $success");

      return success;
    } catch (e) {
      print('Erreur API setPin: $e');
      return false;
    }
  }

  // Vérifier le PIN de l'utilisateur
  Future<bool> verifyPin(int userId, String pin) async {
    try {
      final headers = await _getHeaders();

      final response = await http.post(
        Uri.parse('$baseUrl/auth.php/verify-pin'),
        headers: headers,
        body: json.encode({'user_id': userId, 'pin': pin}),
      );

      final data = json.decode(response.body);
      return response.statusCode == 200 && data['success'];
    } catch (e) {
      print('Erreur API verifyPin: $e');
      return false;
    }
  }

  // Connexion avec PIN (Nouvelle méthode de connexion)
  Future<Map<String, dynamic>?> loginWithPin(String phone, String pin) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth.php/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'phone': phone, 'pin': pin}),
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success']) {
        final userData = data['data'];

        // Sauvegarder l'ID utilisateur localement
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('user_id', userData['id']);

        return userData;
      } else {
        throw Exception(data['message'] ?? 'Connexion échouée');
      }
    } catch (e) {
      print('Erreur API loginWithPin: $e');
      rethrow;
    }
  }

  // Récupérer le profil utilisateur
  Future<Map<String, dynamic>?> getUserProfile(int userId) async {
    try {
      final headers = await _getHeaders();

      final response = await http.get(
        Uri.parse('$baseUrl/auth.php/profile/$userId'),
        headers: headers,
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success']) {
        return data['data'];
      } else {
        throw Exception(
          data['message'] ?? 'Erreur lors de la récupération du profil',
        );
      }
    } catch (e) {
      print('Erreur API getUserProfile: $e');
      return null;
    }
  }

  // Mettre à jour le profil utilisateur
  Future<Map<String, dynamic>?> updateUserProfile({
    required int userId,
    required String name,
    String? email,
  }) async {
    try {
      final headers = await _getHeaders();

      final response = await http.post(
        Uri.parse('$baseUrl/auth.php/update-profile'),
        headers: headers,
        body: json.encode({
          'user_id': userId,
          'name': name,
          if (email != null) 'email': email,
        }),
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success']) {
        return data['data'];
      } else {
        throw Exception(
          data['message'] ?? 'Erreur lors de la mise à jour du profil',
        );
      }
    } catch (e) {
      print('Erreur API updateUserProfile: $e');
      return null;
    }
  }

  // Obtenir l'ID utilisateur sauvegardé localement
  Future<int?> getSavedUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('user_id');
  }

  // Effacer les données locales
  Future<void> clearLocalData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // Déconnexion complète
  Future<void> logout() async {
    await _authService.signOut();
    await clearLocalData();
  }

  // ============ TONTINES ============

  // Créer une tontine
  Future<Map<String, dynamic>?> createTontine({
    required String name,
    required String description,
    required double amount,
    required String frequency,
    required String startDate,
    required int maxMembers,
    required int createdBy,
    String? uniqueCode,
    List<String>? invitedPhones,
  }) async {
    try {
      final headers = await _getHeaders();

      final response = await http.post(
        Uri.parse('$baseUrl/tontines.php'),
        headers: headers,
        body: json.encode({
          'name': name,
          'description': description,
          'amount': amount,
          'frequency': frequency,
          'start_date': startDate,
          'max_members': maxMembers,
          'created_by': createdBy,
          if (uniqueCode != null) 'unique_code': uniqueCode,
          if (invitedPhones != null) 'invited_phones': invitedPhones,
        }),
      );

      final data = json.decode(response.body);

      if (response.statusCode == 201 && data['success']) {
        return data['data'];
      } else {
        final errorMessage = data['message'] ?? 'Erreur lors de la création';
        final detailedError = data['error'] ?? '';
        throw Exception(
          '$errorMessage ${detailedError.isNotEmpty ? "($detailedError)" : ""}',
        );
      }
    } catch (e) {
      print('Erreur API createTontine: $e');
      rethrow; // Rethrow to allow UI to catch specific message
    }
  }

  // Récupérer les tontines d'un utilisateur
  Future<List<Map<String, dynamic>>> getUserTontines(int userId) async {
    try {
      final headers = await _getHeaders();

      final response = await http.get(
        Uri.parse('$baseUrl/tontines.php/user/$userId'),
        headers: headers,
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success']) {
        return List<Map<String, dynamic>>.from(data['data']);
      } else {
        throw Exception(data['message'] ?? 'Erreur lors de la récupération');
      }
    } catch (e) {
      print('Erreur API getUserTontines: $e');
      return [];
    }
  }

  // Récupérer les détails d'une tontine
  Future<Map<String, dynamic>?> getTontineDetails(int tontineId) async {
    try {
      final headers = await _getHeaders();

      final response = await http.get(
        Uri.parse('$baseUrl/tontines.php/$tontineId'),
        headers: headers,
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success']) {
        return data['data'];
      } else {
        throw Exception(data['message'] ?? 'Erreur lors de la récupération');
      }
    } catch (e) {
      print('Erreur API getTontineDetails: $e');
      return null;
    }
  }

  // Supprimer une tontine
  Future<bool> deleteTontine(int tontineId) async {
    try {
      final headers = await _getHeaders();

      final response = await http.delete(
        Uri.parse('$baseUrl/tontines.php/$tontineId'),
        headers: headers,
      );

      final data = json.decode(response.body);
      return response.statusCode == 200 && data['success'];
    } catch (e) {
      print('Erreur API deleteTontine: $e');
      return false;
    }
  }

  // Ajouter un membre à une tontine
  Future<bool> addMemberToTontine(int tontineId, int userId) async {
    try {
      final headers = await _getHeaders();

      final response = await http.post(
        Uri.parse('$baseUrl/tontines.php/$tontineId/members'),
        headers: headers,
        body: json.encode({'user_id': userId}),
      );

      final data = json.decode(response.body);
      return response.statusCode == 200 && data['success'];
    } catch (e) {
      print('Erreur API addMemberToTontine: $e');
      return false;
    }
  }

  // Récupérer les membres d'une tontine
  Future<List<Map<String, dynamic>>> getTontineMembers(int tontineId) async {
    try {
      final headers = await _getHeaders();

      final response = await http.get(
        Uri.parse('$baseUrl/tontines.php/$tontineId/members'),
        headers: headers,
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success']) {
        return List<Map<String, dynamic>>.from(data['data']);
      } else {
        throw Exception(data['message'] ?? 'Erreur lors de la récupération');
      }
    } catch (e) {
      print('Erreur API getTontineMembers: $e');
      return [];
    }
  }

  // ============ TRANSACTIONS ============

  // Créer une transaction
  Future<bool> createTransaction({
    required int tontineId,
    required int userId,
    required double amount,
    required String type,
    String? description,
  }) async {
    try {
      final headers = await _getHeaders();

      final response = await http.post(
        Uri.parse('$baseUrl/transactions.php'),
        headers: headers,
        body: json.encode({
          'tontine_id': tontineId,
          'user_id': userId,
          'amount': amount,
          'type': type,
          if (description != null) 'description': description,
        }),
      );

      final data = json.decode(response.body);
      return response.statusCode == 201 && data['success'];
    } catch (e) {
      print('Erreur API createTransaction: $e');
      return false;
    }
  }

  // Récupérer les transactions d'une tontine
  Future<List<Map<String, dynamic>>> getTontineTransactions(
    int tontineId,
  ) async {
    try {
      final headers = await _getHeaders();

      final response = await http.get(
        Uri.parse('$baseUrl/transactions.php/tontine/$tontineId'),
        headers: headers,
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success']) {
        return List<Map<String, dynamic>>.from(data['data']);
      } else {
        throw Exception(data['message'] ?? 'Erreur lors de la récupération');
      }
    } catch (e) {
      print('Erreur API getTontineTransactions: $e');
      return [];
    }
  }

  // Récupérer les transactions d'un utilisateur
  Future<List<Map<String, dynamic>>> getUserTransactions(int userId) async {
    try {
      final headers = await _getHeaders();

      final response = await http.get(
        Uri.parse('$baseUrl/transactions.php/user/$userId'),
        headers: headers,
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success']) {
        return List<Map<String, dynamic>>.from(data['data']);
      } else {
        throw Exception(data['message'] ?? 'Erreur lors de la récupération');
      }
    } catch (e) {
      print('Erreur API getUserTransactions: $e');
      return [];
    }
  }

  // ============ INVITATION & RECHERCHE ============

  // Rejoindre une tontine via code unique
  Future<Map<String, dynamic>?> joinTontineByCode(
    String code,
    int userId,
  ) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/tontines.php/join'),
        headers: headers,
        body: json.encode({'code': code, 'user_id': userId}),
      );

      final data = json.decode(response.body);
      if (response.statusCode == 200 && data['success']) {
        return data['data']; // Retourne les infos de la tontine
      } else {
        throw Exception(
          data['message'] ?? 'Erreur lors de la tentative de rejoindre',
        );
      }
    } catch (e) {
      print('Erreur API joinTontineByCode: $e');
      rethrow;
    }
  }

  // Rechercher des utilisateurs
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/auth.php/search?q=${Uri.encodeComponent(query)}'),
        headers: headers,
      );

      final data = json.decode(response.body);
      if (response.statusCode == 200 && data['success']) {
        return List<Map<String, dynamic>>.from(data['data']);
      } else {
        return [];
      }
    } catch (e) {
      print('Erreur API searchUsers: $e');
      return [];
    }
  }

  // Envoyer une invitation par téléphone
  Future<Map<String, dynamic>> sendInvitePhone({
    required String phone,
    required int tontineId,
    required String tontineName,
    required String uniqueCode,
  }) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/tontines.php/invite-phone'),
        headers: headers,
        body: json.encode({
          'phone': phone,
          'tontine_id': tontineId,
          'tontine_name': tontineName,
          'unique_code': uniqueCode,
        }),
      );

      final data = json.decode(response.body);
      return {
        'success': response.statusCode == 200 && data['success'],
        'message': data['message'] ?? 'Erreur inconnue',
      };
    } catch (e) {
      print('Erreur API sendInvitePhone: $e');
      return {'success': false, 'message': 'Erreur de connexion: $e'};
    }
  }

  // Exécuter un tirage
  Future<Map<String, dynamic>> runDraw({
    required int tontineId,
    int? winnerId,
  }) async {
    try {
      final headers = await _getHeaders();
      final body = winnerId != null
          ? json.encode({'winner_id': winnerId})
          : json.encode({});

      print('API runDraw - URL: $baseUrl/tontines.php/$tontineId/run-draw');
      print('API runDraw - Body: $body');

      final response = await http.post(
        Uri.parse('$baseUrl/tontines.php/$tontineId/run-draw'),
        headers: headers,
        body: body,
      );

      print('API runDraw - Status: ${response.statusCode}');
      print('API runDraw - Response: ${response.body}');

      final data = json.decode(response.body);
      return {
        'success': response.statusCode == 200 && data['success'],
        'message': data['message'] ?? 'Erreur inconnue',
        'data': data['data'],
        'error_details':
            data['error'] ?? data['message'], // Capture detailed error
      };
    } catch (e) {
      print('Erreur API runDraw: $e');
      return {'success': false, 'message': 'Erreur de connexion: $e'};
    }
  }
}
