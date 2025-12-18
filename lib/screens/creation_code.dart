import 'package:flutter/material.dart';
import 'pade_d_acces.dart'; // Page d'accès avec saisie du PIN
import 'package:pin_code_fields/pin_code_fields.dart';

class CreateAndConfirmCodePage extends StatefulWidget {
  const CreateAndConfirmCodePage({super.key});

  @override
  State<CreateAndConfirmCodePage> createState() =>
      _CreateAndConfirmCodePageState();
}

class _CreateAndConfirmCodePageState extends State<CreateAndConfirmCodePage> {
  TextEditingController pinController = TextEditingController();
  TextEditingController confirmPinController = TextEditingController();
  bool isPinFilled = false;
  bool isConfirmFilled = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text(
          "Créer un code",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            const Text(
              "Créez votre code PIN à 4 chiffres",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            PinCodeTextField(
              appContext: context,
              length: 4,
              controller: pinController,
              keyboardType: TextInputType.number,
              onChanged: (value) {
                setState(() => isPinFilled = value.length == 4);
              },
              pinTheme: PinTheme(
                shape: PinCodeFieldShape.box,
                borderRadius: BorderRadius.circular(8),
                fieldHeight: 50,
                fieldWidth: 40,
                inactiveColor: Colors.grey.shade300,
                activeColor: const Color(0xFF00966C),
                selectedColor: const Color(0xFF00966C),
              ),
            ),
            const SizedBox(height: 30),
            const Text(
              "Confirmez votre code PIN",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            PinCodeTextField(
              appContext: context,
              length: 4,
              controller: confirmPinController,
              keyboardType: TextInputType.number,
              onChanged: (value) {
                setState(() => isConfirmFilled = value.length == 4);
              },
              pinTheme: PinTheme(
                shape: PinCodeFieldShape.box,
                borderRadius: BorderRadius.circular(8),
                fieldHeight: 50,
                fieldWidth: 40,
                inactiveColor: Colors.grey.shade300,
                activeColor: const Color(0xFF00966C),
                selectedColor: const Color(0xFF00966C),
              ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00966C),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: (isPinFilled && isConfirmFilled)
                    ? () {
                        if (pinController.text == confirmPinController.text) {
                          // ✅ PIN correct → redirection vers LoginCodePage
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                "Code créé avec succès ✅ Redirection...",
                              ),
                              backgroundColor: Colors.green,
                              duration: Duration(seconds: 1),
                            ),
                          );

                          Future.delayed(const Duration(seconds: 1), () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LoginCodePage(),
                              ),
                            );
                          });
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Les codes ne correspondent pas ❌"),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    : null,
                child: const Text(
                  "Valider",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
