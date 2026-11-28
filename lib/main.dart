import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'controllers/auth_controller.dart';
import 'controllers/ids_controller.dart';
import 'firebase_options.dart';
import 'views/home_view.dart';
import 'views/login_view.dart';
import 'views/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (error, stackTrace) {
    debugPrint('Firebase initialization failed: $error\n$stackTrace');
    runApp(SetupErrorApp(message: error.toString()));
    return;
  }

  runApp(const _AppProviders(child: IdsApp()));
}

class _AppProviders extends StatelessWidget {
  final Widget child;

  const _AppProviders({required this.child});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthController()),
        ChangeNotifierProvider(create: (_) => IdsController()),
      ],
      child: child,
    );
  }
}

class IdsApp extends StatelessWidget {
  const IdsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IDS NSL-KDD',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    // Select only the fields needed so unrelated AuthController updates
    // don't needlessly rebuild the root view.
    final isReady = context.select<AuthController, bool>((c) => c.ready);
    final isAuthenticated = context.select<AuthController, bool>(
          (c) => c.user != null,
    );

    if (!isReady) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return isAuthenticated ? const HomeView() : const LoginView();
  }
}

class SetupErrorApp extends StatelessWidget {
  final String message;

  const SetupErrorApp({required this.message, super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IDS NSL-KDD — Configuration Error',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: SelectableText(
                  "Firebase n'est pas configuré.\n\n"
                      "Lance « flutterfire configure » à la racine du projet, "
                      "puis relance l'application.\n\n"
                      "Détails : $message",
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}