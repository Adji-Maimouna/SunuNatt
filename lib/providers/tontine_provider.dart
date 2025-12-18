import 'package:flutter/material.dart';
import '../models/tontine_model.dart';
import '../services/api_service.dart';

class TontineProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<TontineModel> _tontines = [];
  TontineModel? _selectedTontine;
  bool _isLoading = false;
  String? _error;

  List<TontineModel> get tontines => _tontines;
  TontineModel? get selectedTontine => _selectedTontine;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Charger les tontines d'un utilisateur
  Future<void> loadUserTontines(int userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final tontinesData = await _apiService.getUserTontines(userId);
      _tontines = tontinesData
          .map((data) => TontineModel.fromJson(data))
          .toList();
      _error = null;
    } catch (e) {
      _error = e.toString();
      _tontines = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Créer une nouvelle tontine
  Future<TontineModel?> createTontine({
    required String name,
    required String description,
    required double amount,
    required String frequency,
    required DateTime startDate,
    required int maxMembers,
    required int createdBy,
    required String uniqueCode,
    List<String> invitedEmails = const [],
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final tontineData = await _apiService.createTontine(
        name: name,
        description: description,
        amount: amount,
        frequency: frequency,
        startDate: startDate.toIso8601String().split('T')[0],
        maxMembers: maxMembers,
        createdBy: createdBy,
        uniqueCode: uniqueCode,
        invitedEmails: invitedEmails,
      );

      if (tontineData != null) {
        final newTontine = TontineModel.fromJson(tontineData);
        _tontines.insert(0, newTontine);
        _error = null;
        _isLoading = false;
        notifyListeners();
        return newTontine;
      }

      _error = 'Erreur lors de la création';
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  // Supprimer une tontine
  Future<bool> deleteTontine(int tontineId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final success = await _apiService.deleteTontine(tontineId);
      if (success) {
        _tontines.removeWhere((t) => t.id == tontineId);
        if (_selectedTontine?.id == tontineId) {
          _selectedTontine = null;
        }
      }
      _isLoading = false;
      notifyListeners();
      return success;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Sélectionner une tontine
  void selectTontine(TontineModel tontine) {
    _selectedTontine = tontine;
    notifyListeners();
  }

  // Rafraîchir les tontines
  Future<void> refresh(int userId) async {
    await loadUserTontines(userId);
  }

  // Effacer l'erreur
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
