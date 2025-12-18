import 'package:flutter/material.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../services/auth_service.dart';
import '../providers/user_provider.dart';

class CodeConfirmationPage extends StatefulWidget {
  final String phoneNumber;
  const CodeConfirmationPage({super.key, required this.phoneNumber});

  @override
  State<CodeConfirmationPage> createState() => _CodeConfirmationPageState();
}

class _CodeConfirmationPageState extends State<CodeConfirmationPage> {
  TextEditingController codeController = TextEditingController();
  final AuthService _authService = AuthService();
  bool isCodeFilled = false;
  bool _isLoading = false;
  int _remainingSeconds = 88; // 1:28
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    codeController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  void _resendCode() async {
    setState(() {
      _isLoading = true;
      _remainingSeconds = 88;
    });

    await _authService.sendOTP(
      phoneNumber: widget.phoneNumber,
      onCodeSent: (message) {
        setState(() => _isLoading = false);
        _startTimer();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.green),
        );
      },
      onError: (error) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.red),
        );
      },
    );
  }

  void _verifyCode() async {
    if (!isCodeFilled) return;

    setState(() => _isLoading = true);

    final userCredential = await _authService.verifyOTP(
      smsCode: codeController.text,
      onError: (error) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: Colors.red, content: Text(error)),
        );
      },
    );

    // En mode DEV, même si userCredential est null, on continue
    if (userCredential != null || _authService.currentUser != null) {
      if (mounted) {
        if (userCredential != null) {
          Provider.of<UserProvider>(
            context,
            listen: false,
          ).setUser(userCredential.user);
        }

        setState(() => _isLoading = false);

        // Redirection vers la page d'enregistrement utilisateur
        Navigator.pushReplacementNamed(context, '/user-registration');
      }
    } else {
      setState(() => _isLoading = false);
    }
  }

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAF9),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "Confirmation",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline, color: Colors.black54),
            onPressed: () {},
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            const Text(
              "Entrer le code reçu",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Nous avons envoyé un code à ${widget.phoneNumber}.",
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 30),

            /// Champs PIN
            PinCodeTextField(
              appContext: context,
              length: 6,
              controller: codeController,
              keyboardType: TextInputType.number,
              animationType: AnimationType.fade,
              pinTheme: PinTheme(
                shape: PinCodeFieldShape.box,
                borderRadius: BorderRadius.circular(10),
                fieldHeight: 50,
                fieldWidth: 40,
                inactiveColor: Colors.grey.shade300,
                activeColor: Colors.green,
                selectedColor: const Color(0xFF009E60),
              ),
              onChanged: (value) {
                setState(() => isCodeFilled = value.length == 6);
              },
            ),

            const SizedBox(height: 16),

            Text(
              "Expire dans ${_formatTime(_remainingSeconds)}",
              style: TextStyle(
                color: _remainingSeconds < 30
                    ? Colors.red
                    : Colors.grey.shade600,
                fontWeight: _remainingSeconds < 30
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),

            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                OutlinedButton(
                  onPressed: () {},
                  child: const Text("Saisir manuellement"),
                ),
                OutlinedButton(
                  onPressed: () {},
                  child: const Text("Auto-remplir SMS"),
                ),
              ],
            ),

            const SizedBox(height: 30),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F3E7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Vous n'avez pas reçu le code ?"),
                  TextButton(
                    onPressed: _remainingSeconds == 0 ? _resendCode : null,
                    child: Text(
                      _remainingSeconds == 0 ? "Renvoyer" : "Attendre...",
                      style: TextStyle(
                        color: _remainingSeconds == 0
                            ? const Color(0xFF009E60)
                            : Colors.grey,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(),

            /// Boutons du bas
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Annuler"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF009E60),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: (_isLoading || !isCodeFilled)
                        ? null
                        : _verifyCode,
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : const Text(
                            "Confirmer",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
