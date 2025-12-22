import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'tontine_membre_screen.dart';
import 'create_tontine.dart';
import '../providers/user_provider.dart';
import '../providers/tontine_provider.dart';
import '../models/tontine_model.dart';
import '../services/api_service.dart';

class UserInfoScreen extends StatefulWidget {
  const UserInfoScreen({super.key});

  @override
  State<UserInfoScreen> createState() => _UserInfoScreenState();
}

class _UserInfoScreenState extends State<UserInfoScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTontines();
  }

  Future<void> _loadTontines() async {
    setState(() => _isLoading = true);

    try {
      // Récupérer l'ID utilisateur
      var userId = await _apiService.getSavedUserId();

      // Si l'ID n'est pas trouvé localement (ex: après un bug ou nouvelle install),
      // on essaie de le récupérer via le token Firebase
      if (userId == null) {
        print("UserID manquant, tentative de récupération...");
        final userData = await _apiService.verifyFirebaseToken();
        if (userData != null) {
          userId = userData['id'];
        }
      }

      if (userId != null && mounted) {
        // Charger les tontines depuis le backend
        await Provider.of<TontineProvider>(
          context,
          listen: false,
        ).loadUserTontines(userId);
      }
    } catch (e) {
      print('Erreur chargement tontines: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _refreshTontines() async {
    final userId = await _apiService.getSavedUserId();
    if (userId != null && mounted) {
      await Provider.of<TontineProvider>(
        context,
        listen: false,
      ).refresh(userId);
    }
  }

  Future<void> _handleLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Déconnexion'),
          ),
        ],
      ),
    );

    if (shouldLogout == true && mounted) {
      // Afficher un indicateur de chargement
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const Center(child: CircularProgressIndicator()),
      );

      await _apiService.logout();

      if (mounted) {
        // Nettoyer le UserProvider
        Provider.of<UserProvider>(context, listen: false).clearUser();

        // Fermer le dialog de chargement
        Navigator.pop(context);

        // Rediriger vers la page de connexion (Splash ou Login)
        // On suppose que la route '/' ou '/login' existe.
        // Si '/start' est votre page de démarrage, utilisez celle-là.
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil('/login', (route) => false);
      }
    }
  }

  void _showJoinTontineDialog() {
    final codeController = TextEditingController();
    bool isJoining = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Rejoindre une tontine'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Entrez le code unique reçu par invitation.'),
              const SizedBox(height: 16),
              TextField(
                controller: codeController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Code (ex: ABC12345)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (isJoining) ...[
                const SizedBox(height: 16),
                const CircularProgressIndicator(),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: isJoining
                  ? null
                  : () async {
                      if (codeController.text.length < 4) return;
                      setState(() => isJoining = true);

                      try {
                        final userId = await _apiService.getSavedUserId();
                        if (userId == null) {
                          throw Exception("Utilisateur non connecté");
                        }

                        final tontine = await _apiService.joinTontineByCode(
                          codeController.text.toUpperCase(),
                          userId,
                        );

                        if (mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                "Bienvenue dans la tontine '${tontine?['name']}' !",
                              ),
                              backgroundColor: const Color(0xFF00966C),
                            ),
                          );
                          _refreshTontines();
                        }
                      } catch (e) {
                        if (mounted) {
                          setState(() => isJoining = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                "Erreur: ${e.toString().replaceAll('Exception: ', '')}",
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00966C),
              ),
              child: const Text('Rejoindre'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),

      // 🟢 Bouton flottant "Créer une tontine"
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => CreateTontineScreen()),
          );

          // Rafraîchir si une tontine a été créée
          if (result == true) {
            _refreshTontines();
          }
        },
        backgroundColor: const Color(0xFF00966C),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          "Créer une tontine",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ),

      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshTontines,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 👤 Barre du haut (photo + nom + cloche)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: () {
                        Navigator.pushNamed(context, '/profile');
                      },
                      child: Consumer<UserProvider>(
                        builder: (context, userProvider, child) {
                          final userName = userProvider.displayName;

                          return Row(
                            children: [
                              CircleAvatar(
                                radius: 25,
                                backgroundColor: const Color(0xFF00966C),
                                child: Text(
                                  userName.isNotEmpty
                                      ? userName[0].toUpperCase()
                                      : 'U',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                userName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.notifications_none_rounded,
                            size: 30,
                            color: Colors.black87,
                          ),
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Aucune nouvelle notification."),
                              ),
                            );
                          },
                        ),
                        PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'logout') {
                              _handleLogout();
                            }
                          },
                          itemBuilder: (BuildContext context) {
                            return [
                              PopupMenuItem<String>(
                                value: 'logout',
                                child: Row(
                                  children: [
                                    Icon(Icons.logout, color: Colors.red),
                                    SizedBox(width: 8),
                                    Text('Déconnexion'),
                                  ],
                                ),
                              ),
                            ];
                          },
                          icon: const Icon(
                            Icons.more_vert,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                // 🔹 Carte "Rejoindre une tontine"
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00966C), Color(0xFF007F5F)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00966C).withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Text(
                        "Vous avez un code d'invitation ?",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _showJoinTontineDialog,
                          icon: const Icon(Icons.vpn_key, size: 18),
                          label: const Text("Rejoindre une tontine"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF00966C),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                // 🧾 Liste des tontines
                const Text(
                  "Vos tontines",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 12),

                // Afficher les tontines depuis le provider
                Consumer<TontineProvider>(
                  builder: (context, tontineProvider, child) {
                    if (_isLoading || tontineProvider.isLoading) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(40.0),
                          child: CircularProgressIndicator(
                            color: Color(0xFF00966C),
                          ),
                        ),
                      );
                    }

                    if (tontineProvider.error != null) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(40.0),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                size: 48,
                                color: Colors.red,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Erreur: ${tontineProvider.error}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.red),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _refreshTontines,
                                child: const Text('Réessayer'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    if (tontineProvider.tontines.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(40.0),
                          child: Column(
                            children: [
                              Icon(
                                Icons.group_add,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Aucune tontine',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Créez votre première tontine\npour commencer !',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.grey[500]),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    // Afficher les tontines
                    return Column(
                      children: tontineProvider.tontines
                          .map((tontine) => _buildTontineCard(context, tontine))
                          .toList(),
                    );
                  },
                ),

                const SizedBox(height: 100), // espace sous le bouton flottant
              ],
            ),
          ),
        ),
      ),
    );
  }

  // 🔹 Widget pour une carte de tontine
  Widget _buildTontineCard(BuildContext context, TontineModel tontine) {
    final bool isActive = tontine.status == 'active';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre + statut + rôle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  tontine.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Row(
                children: [
                  // Statut
                  Container(
                    decoration: BoxDecoration(
                      color: isActive
                          ? const Color(0xFFE6F5EE)
                          : const Color(0xFFF2F2F2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text(
                      tontine.statusText,
                      style: TextStyle(
                        color: isActive
                            ? const Color(0xFF00966C)
                            : Colors.grey[600],
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Rôle
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F2F2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text(
                      tontine.userRole,
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 6),
          Text(
            '${tontine.frequencyText} • ${tontine.membersText}',
            style: const TextStyle(color: Colors.grey),
          ),

          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                tontine.formattedAmount,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  // Sélectionner la tontine et naviguer
                  Provider.of<TontineProvider>(
                    context,
                    listen: false,
                  ).selectTontine(tontine);

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TontineDetailScreen(tontine: tontine),
                    ),
                  );
                },
                icon: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                label: const Text(
                  "Voir détails",
                  style: TextStyle(fontSize: 13),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF00966C),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
