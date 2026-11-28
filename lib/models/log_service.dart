import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'analysis_result.dart';
import 'log_entry.dart';

/// Journalisation dans Firestore. Ces journaux ne servent QUE à l'historique :
/// ils ne sont jamais utilisés pour entraîner ou modifier le modèle.
class LogService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  User? get _user => FirebaseAuth.instance.currentUser;

  /// Connexion, inscription, déconnexion.
  Future<void> logAuth(String event, String? method) async {
    final u = _user;
    if (u == null) return;
    try {
      await _db.collection('auth_logs').add({
        'uid': u.uid,
        'email': u.email,
        'event': event,
        'method': method,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('auth log: $e');
    }
  }

  /// Résumé d'une analyse (pas les lignes du CSV).
  Future<void> logAnalysis(String fileName, AnalysisResult r) async {
    final u = _user;
    if (u == null) return;
    final countries = <String, int>{};
    for (final l in r.geo.locations) {
      countries[l.country] = (countries[l.country] ?? 0) + l.count;
    }
    try {
      await _db.collection('analysis_logs').add({
        'uid': u.uid,
        'email': u.email,
        'fileName': fileName,
        'total': r.total,
        'normal': r.normal,
        'attacks': r.attacks,
        'f1': r.metrics?.f1,
        'countries': countries,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('analysis log: $e');
    }
  }

  /// Historique de l'utilisateur connecté (trié côté client pour éviter un index Firestore).
  Stream<List<LogEntry>> analyses() {
    final u = _user;
    if (u == null) return const Stream.empty();
    return _db
        .collection('analysis_logs')
        .where('uid', isEqualTo: u.uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => LogEntry.fromMap(d.data())).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }
}
