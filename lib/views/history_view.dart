import 'package:flutter/material.dart';

import '../models/log_entry.dart';
import '../models/log_service.dart';
import 'theme.dart';

class HistoryView extends StatefulWidget {
  const HistoryView({super.key});

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  late final Stream<List<LogEntry>> _stream = LogService().analyses();

  String _fmt(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: kBg, title: const Text('Historique des analyses')),
      body: StreamBuilder<List<LogEntry>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('Erreur : ${snap.error}'));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final items = snap.data!;
          if (items.isEmpty) return const Center(child: Text('Aucune analyse enregistrée.'));
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final e = items[i];
              final countries = e.countries.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));
              return Panel(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.fileName, style: const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(_fmt(e.createdAt), style: const TextStyle(color: kMuted, fontSize: 12)),
                          if (e.f1 != null)
                            Text('F1-score : ${(e.f1! * 100).toStringAsFixed(2)} %',
                                style: const TextStyle(color: kMuted, fontSize: 12)),
                          if (countries.isNotEmpty)
                            Text(
                              'Origines : ${countries.take(3).map((c) => '${c.key} (${c.value})').join(', ')}',
                              style: const TextStyle(color: kMuted, fontSize: 12),
                            ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('${e.attacks} attaques',
                            style: const TextStyle(
                                color: Color(0xFFFF5C5C), fontWeight: FontWeight.bold)),
                        Text('sur ${e.total} connexions',
                            style: const TextStyle(color: kMuted, fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
