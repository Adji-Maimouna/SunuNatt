import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'config/router.dart';
import 'providers/user_provider.dart';
import 'providers/tontine_provider.dart';
import 'services/auth_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const InitializationApp());
}

class InitializationApp extends StatefulWidget {
  const InitializationApp({super.key});

  @override
  State<InitializationApp> createState() => _InitializationAppState();
}

class _InitializationAppState extends State<InitializationApp> {
  late final Future<void> _initializationFuture;

  @override
  void initState() {
    super.initState();
    _initializationFuture = _initFirebase();
  }

  Future<void> _initFirebase() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
    } catch (e) {
      // Ignore duplicate app error (can happen during hot restart)
      debugPrint("Firebase init error (safe to ignore): $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _initializationFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          return const MyApp();
        }

        // Écran de chargement pendant l'initialisation
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Poppins'),
          home: const Scaffold(
            backgroundColor: Colors.white,
            body: Center(
              child: CircularProgressIndicator(
                color: Color(0xFF1E3A8A),
              ),
            ),
          ),
        );
      },
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => TontineProvider()),
        Provider<AuthService>(create: (_) => AuthService()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'SunuNatt',
        onGenerateRoute: AppRouter.generateRoute,
        initialRoute: AppRouter.splash,
        theme: ThemeData(
          fontFamily: 'Poppins',
          primaryColor: const Color(0xFF1E3A8A),
          useMaterial3: true,
        ),
      ),
    );
  }
}
