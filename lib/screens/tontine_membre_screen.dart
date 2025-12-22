import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import '../models/tontine_model.dart';
import '../services/api_service.dart';
import '../providers/tontine_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/user_provider.dart';

class TontineDetailScreen extends StatefulWidget {
  final TontineModel tontine;

  const TontineDetailScreen({super.key, required this.tontine});

  @override
  State<TontineDetailScreen> createState() => _TontineDetailScreenState();
}

class _TontineDetailScreenState extends State<TontineDetailScreen> {
  int _selectedTabIndex = 0; // 0=Membres, 1=Paiements
  final String _selectedPaymentFilter = 'Tous';
  bool _isLoading = true;
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _transactions = [];
  final ApiService _apiService = ApiService();

  late TontineModel _tontine;

  @override
  void initState() {
    super.initState();
    _tontine = widget.tontine;
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);

    try {
      // Charger les détails à jour de la tontine pour avoir la balance correcte
      final tontineData = await _apiService.getTontineDetails(
        widget.tontine.id,
      );
      final members = await _apiService.getTontineMembers(widget.tontine.id);
      final transactions = await _apiService.getTontineTransactions(
        widget.tontine.id,
      );

      if (mounted) {
        setState(() {
          if (tontineData != null) {
            // Preserver le rôle utilisateur car l'API getDetails ne le renvoie pas (elle ne connait pas le user context)
            tontineData['user_role'] = widget.tontine.userRole;
            _tontine = TontineModel.fromJson(tontineData);
          }
          _members = members;
          _transactions = transactions;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Erreur chargement détails: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer la tontine'),
        content: const Text(
          'Êtes-vous sûr de vouloir supprimer cette tontine ? Cette action est irréversible et supprimera toutes les données associées.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx); // Fermer le dialogue

              final success = await Provider.of<TontineProvider>(
                context,
                listen: false,
              ).deleteTontine(widget.tontine.id);

              if (success && mounted) {
                Navigator.pop(context); // Retour à l'accueil
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Tontine supprimée avec succès'),
                  ),
                );
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Erreur lors de la suppression'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  // Filtrer les paiements (transactions)
  List<Map<String, dynamic>> get filteredTransactions {
    if (_selectedPaymentFilter == 'Tous') {
      return _transactions;
    } else if (_selectedPaymentFilter == 'Reçus') {
      return _transactions.where((t) {
        final type = t['transaction_type'] ?? t['type'];
        return type == 'contribution';
      }).toList();
    } else {
      // Exemple de filtre, à adapter selon vos besoins
      return _transactions.where((t) {
        final type = t['transaction_type'] ?? t['type'];
        return type != 'contribution';
      }).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: _buildAppBar(),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF00966C)),
            )
          : RefreshIndicator(
              onRefresh: _fetchData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 16),
                    _buildInfoCards(),
                    const SizedBox(height: 16),
                    _buildActionButtons(),
                    const SizedBox(height: 24),
                    _buildTabNavigation(),
                    const SizedBox(height: 16),
                    _buildContent(),
                    const SizedBox(height: 16),
                    _buildTip(),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
    );
  }

  // ============================================
  // APPBAR
  // ============================================
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Color(0xFF1A1A1A)),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(
        _tontine.name,
        style: const TextStyle(
          color: Color(0xFF1A1A1A),
          fontWeight: FontWeight.bold,
        ),
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _tontine.status == 'active'
                ? const Color(0xFF00966C)
                : Colors.grey,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            _tontine.statusText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.only(right: 16),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F1E8),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            _tontine.userRole,
            style: const TextStyle(
              color: Color(0xFF757575),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: Colors.black),
          onSelected: (value) {
            if (value == 'delete') {
              _showDeleteConfirmation(context);
            } else if (value == 'rules') {
              _showRulesDialog(context);
            } else if (value == 'copy_code') {
              Clipboard.setData(ClipboardData(text: _tontine.uniqueCode));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Code tontine copié : ${_tontine.uniqueCode}'),
                  backgroundColor: const Color(0xFF00966C),
                ),
              );
            }
          },
          itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
            const PopupMenuItem<String>(
              value: 'rules',
              child: Row(
                children: [
                  Icon(Icons.rule, color: Colors.blueGrey, size: 20),
                  SizedBox(width: 8),
                  Text('Règles', style: TextStyle(color: Color(0xFF1A1A1A))),
                ],
              ),
            ),
            if (_tontine.userRole == 'Gestionnaire') ...[
              const PopupMenuItem<String>(
                value: 'copy_code',
                child: Row(
                  children: [
                    Icon(Icons.copy, color: Color(0xFF00966C), size: 20),
                    SizedBox(width: 8),
                    Text('Copier le code',
                        style: TextStyle(color: Color(0xFF1A1A1A))),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Text('Supprimer', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  // ============================================
  // HEADER
  // ============================================
  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${_tontine.frequencyText} • ${_tontine.membersText}',
            style: const TextStyle(fontSize: 14, color: Color(0xFF9E9E9E)),
          ),
          Text(
            _tontine.formattedAmount,
            style: const TextStyle(fontSize: 14, color: Color(0xFF9E9E9E)),
          ),
        ],
      ),
    );
  }

  // ============================================
  // CARTES D'INFORMATION
  // ============================================
  Widget _buildInfoCards() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: _selectedTabIndex == 0
          ? _buildMemberInfoCards()
          : _buildPaymentInfoCards(),
    );
  }

  // ============================================
  // LOGIQUE D'INVITATION
  // ============================================
  void _showInviteDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Inviter des membres',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF00966C),
                child: Icon(Icons.person_search, color: Colors.white),
              ),
              title: const Text('Rechercher un utilisateur'),
              subtitle: const Text('Envoyer une invitation directe'),
              onTap: () {
                Navigator.pop(context);
                _showUserSearchDialog();
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.blue,
                child: Icon(Icons.sms, color: Colors.white),
              ),
              title: const Text('Via SMS'),
              onTap: () {
                Navigator.pop(context);
                _showSmsComposeDialog();
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.red,
                child: Icon(Icons.email, color: Colors.white),
              ),
              title: const Text('Via Email'),
              onTap: () {
                Navigator.pop(context);
                _showEmailComposeDialog();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showUserSearchDialog() {
    final searchController = TextEditingController();
    List<Map<String, dynamic>> searchResults = [];
    bool isSearching = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Rechercher un utilisateur'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    labelText: 'Nom, Email ou Téléphone',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: () async {
                        if (searchController.text.length < 2) return;
                        setState(() => isSearching = true);
                        final results = await _apiService.searchUsers(
                          searchController.text,
                        );
                        setState(() {
                          searchResults = results;
                          isSearching = false;
                        });
                      },
                    ),
                  ),
                  onSubmitted: (val) async {
                    if (val.length < 2) return;
                    setState(() => isSearching = true);
                    final results = await _apiService.searchUsers(val);
                    setState(() {
                      searchResults = results;
                      isSearching = false;
                    });
                  },
                ),
                const SizedBox(height: 16),
                if (isSearching)
                  const CircularProgressIndicator()
                else if (searchResults.isEmpty &&
                    searchController.text.length > 2)
                  const Text('Aucun utilisateur trouvé.')
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: searchResults.length,
                      itemBuilder: (ctx, index) {
                        final user = searchResults[index];
                        return ListTile(
                          leading: CircleAvatar(
                            child: Text(user['name']?[0] ?? '?'),
                          ),
                          title: Text(user['name'] ?? 'Inconnu'),
                          subtitle: Text(
                            user['email'] ?? user['phone_number'] ?? '',
                          ),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.send,
                              color: Color(0xFF00966C),
                            ),
                            onPressed: () async {
                              final phone = user['phone_number'];
                              if (phone == null || phone.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Cet utilisateur n\'a pas de numéro de téléphone.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Envoi en cours...'),
                                  duration: Duration(seconds: 1),
                                ),
                              );

                              final result = await _apiService.sendInvitePhone(
                                phone: phone,
                                tontineId: widget.tontine.id,
                                tontineName: widget.tontine.name,
                                uniqueCode: widget.tontine.uniqueCode,
                              );

                              if (result['success']) {
                                if (mounted) {
                                  Navigator.pop(ctx); // Fermer le dialog
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        result['message'] ??
                                            'Opération effectuée !',
                                      ),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                  _fetchData(); // Rafraîchir la liste des membres
                                }
                              } else {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        result['message'] ??
                                            'Échec de l\'opération.',
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            },
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Fermer'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSmsComposeDialog() {
    final phoneController = TextEditingController();
    final messageController = TextEditingController(
      text:
          "Rejoignez ma tontine '${widget.tontine.name}' sur SunuNatt ! Cliquez ici : https://sununatt.com/join/${widget.tontine.id}",
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Inviter par SMS'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Numéro de téléphone',
                hintText: 'Ex: +221 77 123 45 67',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: messageController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Message',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _launchSms(phoneController.text, messageController.text);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00966C),
            ),
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );
  }

  void _showEmailComposeDialog() {
    final emailController = TextEditingController();
    final messageController = TextEditingController(
      text:
          "Bonjour,\n\nRejoignez ma tontine '${widget.tontine.name}' sur SunuNatt !\n\nCliquez ici pour accepter l'invitation : https://sununatt.com/join/${widget.tontine.id}\n\nCordialement.",
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Inviter par Email'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Adresse Email',
                  hintText: 'exemple@email.com',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: messageController,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Message',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _launchEmail(emailController.text, messageController.text);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00966C),
            ),
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );
  }

  Future<void> _launchSms(String phone, String message) async {
    final Uri uri = Uri(
      scheme: 'sms',
      path: phone,
      queryParameters: <String, String>{'body': message},
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible d\'ouvrir l\'application SMS'),
          ),
        );
      }
    }
  }

  Future<void> _launchEmail(String email, String message) async {
    final Uri uri = Uri(
      scheme: 'mailto',
      path: email,
      query: 'subject=Invitation Tontine&body=${Uri.encodeComponent(message)}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible d\'ouvrir l\'application Email'),
          ),
        );
      }
    }
  }

  // ============================================
  // LOGIQUE DE PAIEMENT
  // ============================================
  void _showPaymentOptionsModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choisir le moyen de paiement',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 24),
            _buildPaymentOption(
              name: 'Wave',
              color: const Color(0xFF1DC0F1),
              icon: Icons.waves,
              onTap: () {
                Navigator.pop(ctx);
                _showProviderPaymentDialog('Wave', const Color(0xFF1DC0F1));
              },
            ),
            const SizedBox(height: 16),
            _buildPaymentOption(
              name: 'Orange Money',
              color: const Color(0xFFFF7900),
              icon: Icons.monetization_on,
              onTap: () {
                Navigator.pop(ctx);
                _showProviderPaymentDialog(
                  'Orange Money',
                  const Color(0xFFFF7900),
                );
              },
            ),
            const SizedBox(height: 16),
            _buildPaymentOption(
              name: 'Free Money',
              color: const Color(0xFFE30613),
              icon: Icons.account_balance_wallet,
              onTap: () {
                Navigator.pop(ctx);
                _showProviderPaymentDialog(
                    'Free Money', const Color(0xFFE30613));
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentOption({
    required String name,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 16),
            Text(
              name,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const Spacer(),
            Icon(Icons.arrow_forward_ios, size: 16, color: color),
          ],
        ),
      ),
    );
  }

  void _showProviderPaymentDialog(String providerName, Color themeColor) {
    final amountController = TextEditingController(
      text: widget.tontine.amount.toStringAsFixed(0),
    );
    final phoneController = TextEditingController();

    // Pré-remplir avec le numéro de l'utilisateur si disponible
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    if (userProvider.phoneNumber.isNotEmpty) {
      phoneController.text = userProvider.phoneNumber;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.payment, color: themeColor),
            const SizedBox(width: 10),
            Text('Paiement $providerName'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: themeColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Vous allez effectuer un paiement de simulation via $providerName.',
                style:
                    TextStyle(color: themeColor.withOpacity(0.8), fontSize: 13),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Numéro de téléphone',
                prefixIcon: Icon(Icons.phone_android, color: themeColor),
                border: const OutlineInputBorder(),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: themeColor, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Montant (CFA)',
                prefixIcon: Icon(Icons.attach_money, color: themeColor),
                border: const OutlineInputBorder(),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: themeColor, width: 2),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style: TextButton.styleFrom(foregroundColor: Colors.grey),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _processPayment(
                double.tryParse(amountController.text) ?? widget.tontine.amount,
                provider: providerName,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: themeColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Payer maintenant'),
          ),
        ],
      ),
    );
  }

  Future<void> _processPayment(double amount, {String? provider}) async {
    setState(() => _isLoading = true);

    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final userId = userProvider.dbId ??
          userProvider.user?.uid.hashCode ??
          0; // Fallback ID

      // Simuler le paiement en créant une transaction réelle
      final success = await _apiService.createTransaction(
        tontineId: widget.tontine.id,
        userId: userId, // Assuming integer ID is needed
        amount: amount,
        type: 'contribution',
        description: 'Paiement simulé (${provider ?? "manuel"})',
      );

      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Paiement enregistré avec succès !')),
          );
        }
        await _fetchData(); // Rafraîchir les données
      } else {
        throw Exception('Échec de la transaction');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      // Toujours remettre _isLoading à false
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showRulesDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Règles de la Tontine'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildRuleRow('Fréquence', widget.tontine.frequencyText),
              const Divider(),
              _buildRuleRow('Montant', widget.tontine.formattedAmount),
              const Divider(),
              _buildRuleRow('Membres', widget.tontine.membersText),
              const Divider(),
              _buildRuleRow(
                'Pénalité retard',
                '1 000 CFA / jour',
              ), // À dynamiser
              const Divider(),
              _buildRuleRow('Mode', 'Aléatoire'), // À dynamiser
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Widget _buildRuleRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildMemberInfoCards() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.8,
      children: [
        _buildInfoCard(
          'Prochain paiement',
          _tontine.nextPaymentDate != null
              ? _formatDateFull(_tontine.nextPaymentDate!)
              : '${_tontine.startDate.day} ${_getMonth(_tontine.startDate.month)}',
        ),
        _buildInfoCard('Caisse', '${_tontine.balance.toStringAsFixed(0)} CFA'),
        _buildInfoCard('Membres', '${_members.length}/${_tontine.maxMembers}'),
        _buildInfoCard('Votre rôle', _tontine.userRole),
      ],
    );
  }

  String _getMonth(int month) {
    const months = [
      'Jan',
      'Fév',
      'Mar',
      'Avr',
      'Mai',
      'Juin',
      'Juil',
      'Août',
      'Sep',
      'Oct',
      'Nov',
      'Déc',
    ];
    return months[month - 1];
  }

  String _formatDateFull(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day} ${_getMonth(date.month)}';
    } catch (e) {
      return dateStr;
    }
  }

  Widget _buildPaymentInfoCards() {
    return Row(
      children: [
        Expanded(
          child: _buildInfoCard(
            'Caisse',
            '${_tontine.balance.toStringAsFixed(0)} CFA',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildInfoCard('Transactions', '${_transactions.length}'),
        ),
      ],
    );
  }

  Widget _buildInfoCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F1E8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF9E9E9E)),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A1A),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // BOUTONS D'ACTION
  // ============================================
  Widget _buildActionButtons() {
    final isManager = _tontine.userRole == 'Gestionnaire';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          if (isManager) ...[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _showInviteDialog,
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: const Text('Inviter'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1A1A1A),
                  side: const BorderSide(color: Color(0xFFE0E0E0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _showPaymentOptionsModal,
              icon: const Icon(Icons.payment, size: 18),
              label: const Text('Payer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00966C),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // NAVIGATION PAR ONGLETS
  // ============================================
  Widget _buildTabNavigation() {
    final tabs = ['Membres', 'Transactions', 'Tirages'];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final isSelected = _selectedTabIndex == index;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedTabIndex = index;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isSelected
                          ? const Color(0xFF00966C)
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Text(
                  tabs[index],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected
                        ? const Color(0xFF00966C)
                        : const Color(0xFF9E9E9E),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ============================================
  // CONTENU ONGLETS
  // ============================================
  Widget _buildContent() {
    if (_selectedTabIndex == 0) return _buildMembersList();
    if (_selectedTabIndex == 1) return _buildPaymentsList();
    return _buildDrawsTab();
  }

  Widget _buildDrawsTab() {
    final isManager = _tontine.userRole == 'Gestionnaire';
    final payoutTransactions =
        _transactions.where((t) => t['transaction_type'] == 'payout').toList();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isManager) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _tontine.balance > 0 ? _performDraw : null,
                icon: const Icon(Icons.casino_outlined),
                label: Text(
                  _tontine.drawType == 'random'
                      ? 'Lancer le tirage (Aléatoire)'
                      : 'Effectuer le tirage (Fixe)',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00966C),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            if (_tontine.balance <= 0)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  'La caisse est vide. Attendez des contributions.',
                  style: TextStyle(color: Colors.orange[800], fontSize: 12),
                ),
              ),
            const SizedBox(height: 24),
          ],
          if (!isManager)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        size: 20, color: Colors.blue),
                    const SizedBox(width: 10),
                    const Expanded(
                        child: Text(
                            "Seul le gestionnaire peut lancer un tirage.",
                            style:
                                TextStyle(color: Colors.blue, fontSize: 12))),
                  ],
                ),
              ),
            ),
          const Text(
            'Historique des tirages',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 12),
          if (payoutTransactions.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Text('Aucun tirage effectué.'),
              ),
            )
          else
            ...payoutTransactions.map((t) => _buildTransactionItem(t)),
        ],
      ),
    );
  }

  Future<void> _performDraw() async {
    if (_tontine.drawType == 'fixed') {
      // Pour un tirage fixe, on doit choisir un gagnant
      _showWinnerSelectionDialog();
    } else {
      // Pour un tirage aléatoire, on lance directement
      _confirmAndRunDraw(null);
    }
  }

  void _showWinnerSelectionDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Choisir le gagnant'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _members.length,
            itemBuilder: (context, index) {
              final member = _members[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFF00966C),
                  child: Text(member['name'][0].toUpperCase()),
                ),
                title: Text(member['name']),
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmAndRunDraw(int.parse(member['user_id'].toString()));
                },
              );
            },
          ),
        ),
      ),
    );
  }

  void _confirmAndRunDraw(int? winnerId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmer le tirage'),
        content: Text(
          winnerId == null
              ? 'Voulez-vous lancer le tirage au sort aléatoire ?'
              : 'Voulez-vous attribuer le gain à cet utilisateur ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _runDrawApi(winnerId);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00966C),
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
  }

  Future<void> _runDrawApi(int? winnerId) async {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Exécution du tirage...')));

    final result = await _apiService.runDraw(
      tontineId: _tontine.id,
      winnerId: winnerId,
    );

    if (result['success']) {
      if (mounted) {
        // Trouver le nom du gagnant
        String winnerName = 'un membre';
        if (result['data'] != null && result['data']['winner_id'] != null) {
          final winId = result['data']['winner_id'].toString();
          final winner = _members.firstWhere(
            (m) => m['user_id'].toString() == winId,
            orElse: () => {},
          );
          if (winner.isNotEmpty) {
            winnerName = winner['name'];
          }
        }

        final amount = result['data'] != null
            ? result['data']['amount']
            : _tontine.balance;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Tirage effectué ! Gagnant : $winnerName ($amount CFA)'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 5),
          ),
        );

        // Mettre à jour localement la balance pour feedback immédiat
        setState(() {
          // Créer une copie modifiable des données
          // Note: TontineModel est immutable, on doit probablement recharger
          // Mais on peut forcer le refresh
        });

        await _fetchData(); // Rafraîchir les données (caisse, transactions, etc.)
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Échec du tirage.'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
                label: 'Détails',
                textColor: Colors.white,
                onPressed: () {
                  showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                            title: const Text('Erreur'),
                            content: Text(result['error_details']?.toString() ??
                                'Erreur inconnue'),
                            actions: [
                              TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text('OK'))
                            ],
                          ));
                }),
          ),
        );
      }
    }
  }

  Widget _buildMembersList() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Liste des membres',
                style: TextStyle(fontSize: 16, color: Color(0xFF9E9E9E)),
              ),
              Text(
                '${_members.length} membres',
                style: const TextStyle(fontSize: 14, color: Color(0xFF9E9E9E)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_members.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: Text('Aucun membre pour le moment.')),
            )
          else
            ..._members.map((member) => _buildMemberItem(member)),
        ],
      ),
    );
  }

  Widget _buildMemberItem(Map<String, dynamic> member) {
    String name = member['name'] ?? 'Inconnu';
    final role = member['role'] ?? 'Membre';
    final isCreator =
        member['user_id'].toString() == _tontine.createdBy.toString();

    // Fallback: si le nom est inconnu et c'est l'utilisateur connecté
    if (name == 'Inconnu') {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      // On compare les IDs (attention aux types int/string)
      if (member['user_id'].toString() == userProvider.dbId?.toString()) {
        name = userProvider.displayName; // Utiliser le nom local
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0E0E0), width: 1),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor:
                isCreator ? const Color(0xFF00966C) : Colors.blueGrey,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    if (member['payment_status'] == 'late') ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.red, width: 1),
                        ),
                        child: const Text(
                          'Retardataire',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                    if (isCreator) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Gestionnaire',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF00966C),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  role,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF9E9E9E),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentsList() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          if (filteredTransactions.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: Text('Aucune transaction.')),
            )
          else
            ...filteredTransactions.map((t) => _buildTransactionItem(t)),
        ],
      ),
    );
  }

  Widget _buildTransactionItem(Map<String, dynamic> t) {
    final amount = t['amount'] ?? 0;
    final type = t['transaction_type'] ?? 'contribution';
    final date = t['transaction_date'] ?? '';
    final userName = t['user_name'] ?? 'Utilisateur';

    final isContribution = type == 'contribution';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0E0E0), width: 1),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor:
                isContribution ? const Color(0xFF00966C) : Colors.blueAccent,
            child: Icon(
              isContribution ? Icons.arrow_upward : Icons.arrow_downward,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isContribution
                      ? 'Contribution de $userName'
                      : 'Versement fait à $userName',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                Text(
                  date,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF9E9E9E),
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${isContribution ? '+' : '-'} $amount CFA',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isContribution ? const Color(0xFF00966C) : Colors.red,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          children: [
            const Icon(Icons.construction, size: 48, color: Color(0xFF9E9E9E)),
            const SizedBox(height: 16),
            const Text(
              'Cette section arrive bientôt !',
              style: TextStyle(fontSize: 16, color: Color(0xFF9E9E9E)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTip() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9E6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Text(
            'Astuce',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF9E9E9E),
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Utilisez les boutons "Inviter / Payer" pour gérer votre tontine.',
              style: TextStyle(fontSize: 13, color: Color(0xFF757575)),
            ),
          ),
        ],
      ),
    );
  }
}
