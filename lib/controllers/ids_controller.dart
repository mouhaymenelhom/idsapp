import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../models/analysis_result.dart';
import '../models/ids_api.dart';
import '../models/log_service.dart';

class IdsController extends ChangeNotifier {
  final IdsApi _api = IdsApi();
  final LogService _logs = LogService();

  String baseUrl = _defaultUrl();
  String? fileName;
  Uint8List? _bytes;
  bool loading = false;
  String? error;
  AnalysisResult? result;
  String filter = 'Tous'; // Tous | Normal | Attack | DoS | Probe | R2L | U2R

  static String _defaultUrl() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000'; // émulateur Android -> PC
    }
    return 'http://localhost:8000';
  }

  bool get hasFile => _bytes != null;

  List<PredictionRow> get visibleRows {
    final r = result;
    if (r == null) return const [];
    if (filter == 'Tous') return r.rows;
    if (filter == 'Normal' || filter == 'Attack') {
      return r.rows.where((e) => e.prediction == filter).toList();
    }
    return r.rows.where((e) => e.attackType == filter).toList();
  }

  /// Importer un fichier CSV
  Future<void> pickFile() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'txt'],
      withData: true,
    );
    if (picked == null || picked.files.single.bytes == null) return;
    fileName = picked.files.single.name;
    _bytes = picked.files.single.bytes;
    result = null;
    error = null;
    filter = 'Tous';
    notifyListeners();
  }

  /// Lancer la classification (puis enregistrer un résumé dans le journal Firestore)
  Future<void> analyze() async {
    if (_bytes == null) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      result = await _api.predict(baseUrl, fileName!, _bytes!);
      filter = 'Tous';
      unawaited(_logs.logAnalysis(fileName!, result!));
    } catch (e) {
      result = null;
      error = e.toString().replaceFirst('Exception: ', '');
    }
    loading = false;
    notifyListeners();
  }

  void setFilter(String value) {
    filter = value;
    notifyListeners();
  }

  /// Réinitialise l'écran (à la déconnexion).
  void reset() {
    fileName = null;
    _bytes = null;
    result = null;
    error = null;
    filter = 'Tous';
    notifyListeners();
  }
}
