import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/auth_service.dart';
import '../models/log_service.dart';

class AuthController extends ChangeNotifier {
  final AuthService _service = AuthService();
  final LogService _logs = LogService();
  StreamSubscription<User?>? _sub;

  User? user;
  bool ready = false; // premier état Firebase reçu
  bool loading = false;
  bool registering = true; // true = "Créer un compte", false = "Connexion"
  String? error;

  AuthController() {
    _sub = _service.userChanges.listen((u) {
      user = u;
      ready = true;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  String get displayName {
    final n = user?.displayName;
    return (n != null && n.isNotEmpty) ? n : (user?.email ?? '');
  }

  void toggleMode() {
    registering = !registering;
    error = null;
    notifyListeners();
  }

  Future<void> submit({
    required String first,
    required String last,
    required String email,
    required String password,
    required bool accepted,
  }) async {
    if (!email.contains('@')) return _fail('Adresse e-mail invalide.');
    if (password.length < 6) return _fail('Mot de passe : 6 caractères minimum.');
    if (registering && first.trim().isEmpty) return _fail('Le prénom est obligatoire.');
    if (registering && !accepted) return _fail("Accepte les conditions d'utilisation.");

    await _run(() async {
      if (registering) {
        await _service.signUp(first, last, email, password);
        unawaited(_logs.logAuth('signup', 'password'));
      } else {
        await _service.signIn(email, password);
        unawaited(_logs.logAuth('login', 'password'));
      }
    });
  }

  Future<void> google() => _run(() async {
        await _service.signInWithGoogle();
        unawaited(_logs.logAuth('login', 'google'));
      });

  Future<void> signOut() async {
    await _logs
        .logAuth('logout', null)
        .timeout(const Duration(seconds: 3), onTimeout: () {});
    await _service.signOut();
  }

  void _fail(String message) {
    error = message;
    notifyListeners();
  }

  Future<void> _run(Future<void> Function() action) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      error = _message(e);
    } catch (e) {
      error = 'Erreur : $e';
    }
    loading = false;
    notifyListeners();
  }

  String? _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
      case 'canceled':
      case 'web-context-canceled':
        return null; // l'utilisateur a fermé la fenêtre Google
      case 'invalid-email':
        return 'Adresse e-mail invalide.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-mail ou mot de passe incorrect.';
      case 'email-already-in-use':
        return 'Cet e-mail est déjà utilisé.';
      case 'weak-password':
        return 'Mot de passe trop faible (6 caractères minimum).';
      case 'network-request-failed':
        return 'Pas de connexion réseau.';
      case 'operation-not-allowed':
        return "Ce mode de connexion n'est pas activé dans la console Firebase.";
      default:
        return e.message ?? "Erreur d'authentification (${e.code}).";
    }
  }
}
