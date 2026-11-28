import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/analysis_result.dart';
import 'theme.dart';

/// Carte + liste de l'origine géographique des attaques détectées.
class ThreatSection extends StatelessWidget {
  final GeoInfo geo;
  const ThreatSection(this.geo, {super.key});

  @override
  Widget build(BuildContext context) {
    final byCountry = <String, int>{};
    for (final l in geo.locations) {
      byCountry[l.country] = (byCountry[l.country] ?? 0) + l.count;
    }
    final countries = byCountry.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Origine des menaces", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (!geo.hasIps)
            const Text(
              "Ce CSV ne contient pas de colonne d'adresses IP (src_ip). NSL-KDD n'en contient pas : "
              "l'origine des attaques ne peut donc pas être localisée avec ce fichier.",
              style: TextStyle(color: kMuted),
            )
          else if (geo.locations.isEmpty)
            Text(geo.note ?? 'Aucune localisation trouvée.', style: const TextStyle(color: kMuted))
          else ...[
            SizedBox(
              height: 320,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: FlutterMap(
                  options: const MapOptions(initialCenter: LatLng(25, 10), initialZoom: 1.6),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.ids_app',
                    ),
                    MarkerLayer(
                      markers: [
                        for (final l in geo.locations)
                          Marker(
                            point: LatLng(l.lat, l.lon),
                            width: math.min(44.0, 12 + 5 * math.log(l.count + 1)),
                            height: math.min(44.0, 12 + 5 * math.log(l.count + 1)),
                            child: Tooltip(
                              message:
                                  '${l.city.isEmpty ? '' : '${l.city}, '}${l.country} : ${l.count} attaque(s)',
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xB3FF5C5C),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 1.5),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in countries.take(10))
                  Chip(label: Text('${e.key} · ${e.value}')),
              ],
            ),
            const SizedBox(height: 8),
            for (final l in geo.locations.take(8))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${l.city.isEmpty ? l.country : '${l.city}, ${l.country}'} — ${l.count} attaque(s) (${l.ips.join(', ')})',
                  style: const TextStyle(fontSize: 12, color: kMuted),
                ),
              ),
            if (geo.note != null) ...[
              const SizedBox(height: 8),
              Text(geo.note!, style: const TextStyle(fontSize: 12, color: kMuted)),
            ],
          ],
        ],
      ),
    );
  }
}
