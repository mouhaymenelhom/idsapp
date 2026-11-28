import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'analysis_result.dart';

/// Accès aux données : envoie le CSV à l'API FastAPI et lit la réponse.
class IdsApi {
  Future<AnalysisResult> predict(
      String baseUrl, String fileName, Uint8List bytes) async {
    final url = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final request = http.MultipartRequest('POST', Uri.parse('$url/predict'))
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));

    final response = await request.send().timeout(const Duration(minutes: 3));
    final body = await response.stream.bytesToString();

    if (response.statusCode != 200) {
      String message = 'Erreur serveur (${response.statusCode})';
      try {
        message = jsonDecode(body)['detail'].toString();
      } catch (_) {}
      throw Exception(message);
    }
    return AnalysisResult.fromJson(jsonDecode(body));
  }
}
