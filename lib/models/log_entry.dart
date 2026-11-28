import 'package:cloud_firestore/cloud_firestore.dart';

/// Une analyse enregistrée dans Firestore (collection analysis_logs).
class LogEntry {
  final String fileName;
  final int total, normal, attacks;
  final double? f1;
  final Map<String, int> countries;
  final DateTime createdAt;

  LogEntry({
    required this.fileName,
    required this.total,
    required this.normal,
    required this.attacks,
    required this.f1,
    required this.countries,
    required this.createdAt,
  });

  factory LogEntry.fromMap(Map<String, dynamic> m) => LogEntry(
        fileName: m['fileName'] ?? '',
        total: m['total'] ?? 0,
        normal: m['normal'] ?? 0,
        attacks: m['attacks'] ?? 0,
        f1: (m['f1'] as num?)?.toDouble(),
        countries: ((m['countries'] ?? {}) as Map)
            .map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
        createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
}
