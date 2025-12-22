import 'package:flutter/material.dart';
import 'user_info.dart'; // Page vers laquelle on veut naviguer après code correct

class LoginCodePage extends StatefulWidget {
  const LoginCodePage({super.key});

  @override
  State<LoginCodePage> createState() => _LoginCodePageState();
}

class _LoginCodePageState extends State<LoginCodePage> {
  final List<String> _code = ['', '', '', ''];
  int remainingAttempts = 3;
  bool isLocked = false;

  final String correctCode = "1234";

  void _onNumberTap(String number) {
    if (isLocked) return;

    setState(() {
      for (int i = 0; i < _code.length; i++) {
        if (_code[i].isEmpty) {
          _code[i] = number;
          break;
        }
      }

      if (_code.every((c) => c.isNotEmpty)) {
        _verifyCode();
      }
    });
  }

  void _onDelete() {
    if (isLocked) return;
    setState(() {
      for (int i = _code.length - 1; i >= 0; i--) {
        if (_code[i].isNotEmpty) {
          _code[i] = '';
          break;
        }
      }
    });
  }

  void _verifyCode() {
    String enteredCode = _code.join('');

    if (enteredCode == correctCode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("✅ Code correct ! Redirection vers votre profil..."),
          backgroundColor: Colors.green,
        ),
      );

      // 🔹 Redirection vers la page UserInfo après 1 seconde
      Future.delayed(const Duration(seconds: 1), () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const UserInfoScreen()),
        );
      });
    } else {
      remainingAttempts--;

      if (remainingAttempts <= 0) {
        setState(() => isLocked = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "🚫 Vous avez dépassé le nombre de tentatives.\nVeuillez contacter le service client pour déblocage.",
            ),
            backgroundColor: Colors.redAccent,
            duration: Duration(seconds: 5),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "❌ Code incorrect. Il vous reste $remainingAttempts tentative(s).",
            ),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 3),
          ),
        );
      }

      setState(() {
        for (int i = 0; i < _code.length; i++) {
          _code[i] = '';
        }
      });
    }
  }

  Widget _buildNumberButton(String number) {
    return InkWell(
      onTap: () => _onNumberTap(number),
      borderRadius: BorderRadius.circular(50),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isLocked ? Colors.grey.shade300 : Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.shade200,
              blurRadius: 4,
              offset: const Offset(2, 2),
            ),
          ],
        ),
        child: Text(
          number,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: isLocked ? Colors.grey : Colors.black,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
          child: Column(
            children: [
              SizedBox(
                height: 100,
                child: Image.asset('assets/logo.png', fit: BoxFit.contain),
              ),
              const SizedBox(height: 20),
              Text(
                isLocked ? "Compte bloqué" : "Entrez votre code à 4 chiffres",
                style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(
                  4,
                  (i) => Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _code[i].isNotEmpty
                          ? const Color(0xFF00966C)
                          : Colors.grey.shade300,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                mainAxisSpacing: 20,
                crossAxisSpacing: 20,
                childAspectRatio: 1.3,
                children: [
                  ...List.generate(9, (i) => _buildNumberButton("${i + 1}")),
                  const SizedBox(),
                  _buildNumberButton("0"),
                  InkWell(
                    onTap: _onDelete,
                    borderRadius: BorderRadius.circular(50),
                    child: Icon(
                      Icons.backspace_outlined,
                      size: 28,
                      color: isLocked ? Colors.grey : Colors.black,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              if (isLocked)
                const Text(
                  "⚠️ Compte verrouillé.\nVeuillez contacter le service client au +221 33 123 45 67.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.red, fontSize: 14),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
