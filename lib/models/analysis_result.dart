class PredictionRow {
  final int id;
  final String protocol;
  final String service;
  final String flag;
  final String prediction; // Normal / Attack (modèle binaire)
  final double probability;
  final String? attackType; // DoS / Probe / R2L / U2R (modèle 5 classes)
  final String? actual;
  final String? ip;
  final String? country;
  final String? city;

  PredictionRow({
    required this.id,
    required this.protocol,
    required this.service,
    required this.flag,
    required this.prediction,
    required this.probability,
    this.attackType,
    this.actual,
    this.ip,
    this.country,
    this.city,
  });

  bool get isAttack => prediction == 'Attack';

  /// Texte affiché : le type d'attaque s'il est connu, sinon la prédiction binaire.
  String get label => attackType ?? prediction;

  String get place {
    if (country == null) return '-';
    return (city != null && city!.isNotEmpty) ? '$city, $country' : country!;
  }

  factory PredictionRow.fromJson(Map<String, dynamic> j) => PredictionRow(
        id: j['id'],
        protocol: j['protocol'],
        service: j['service'],
        flag: j['flag'],
        prediction: j['prediction'],
        probability: (j['probability'] as num).toDouble(),
        attackType: j['attack_type'],
        actual: j['actual'],
        ip: j['ip'],
        country: j['country'],
        city: j['city'],
      );
}

class Metrics {
  final double accuracy, precision, recall, f1;
  final int tn, fp, fn, tp;

  Metrics({
    required this.accuracy,
    required this.precision,
    required this.recall,
    required this.f1,
    required this.tn,
    required this.fp,
    required this.fn,
    required this.tp,
  });

  factory Metrics.fromJson(Map<String, dynamic> j) => Metrics(
        accuracy: (j['accuracy'] as num).toDouble(),
        precision: (j['precision'] as num).toDouble(),
        recall: (j['recall'] as num).toDouble(),
        f1: (j['f1'] as num).toDouble(),
        tn: j['tn'],
        fp: j['fp'],
        fn: j['fn'],
        tp: j['tp'],
      );
}

/// Un point sur la carte : une position d'où proviennent des attaques.
class ThreatLocation {
  final String country, city;
  final double lat, lon;
  final int count;
  final List<String> ips;

  ThreatLocation({
    required this.country,
    required this.city,
    required this.lat,
    required this.lon,
    required this.count,
    required this.ips,
  });

  factory ThreatLocation.fromJson(Map<String, dynamic> j) => ThreatLocation(
        country: j['country'] ?? '',
        city: j['city'] ?? '',
        lat: (j['lat'] as num).toDouble(),
        lon: (j['lon'] as num).toDouble(),
        count: j['count'],
        ips: (j['ips'] as List).map((e) => e.toString()).toList(),
      );
}

class GeoInfo {
  final bool hasIps; // le CSV contient-il une colonne d'adresses IP ?
  final String? note;
  final List<ThreatLocation> locations;

  GeoInfo({required this.hasIps, this.note, required this.locations});

  factory GeoInfo.fromJson(Map<String, dynamic>? j) => GeoInfo(
        hasIps: j?['has_ips'] ?? false,
        note: j?['note'],
        locations: ((j?['locations'] ?? []) as List)
            .map((e) => ThreatLocation.fromJson(e))
            .toList(),
      );
}

class AnalysisResult {
  final int total, normal, attacks;
  final Metrics? metrics; // seulement si le CSV contient la colonne d'étiquettes
  final GeoInfo geo;
  final List<PredictionRow> rows;
  final Map<String, int> families; // DoS / Probe / R2L / U2R -> nombre

  AnalysisResult({
    required this.total,
    required this.normal,
    required this.attacks,
    required this.metrics,
    required this.geo,
    required this.rows,
    this.families = const {},
  });

  factory AnalysisResult.fromJson(Map<String, dynamic> j) => AnalysisResult(
        total: j['total'],
        normal: j['normal'],
        attacks: j['attacks'],
        metrics: j['metrics'] == null ? null : Metrics.fromJson(j['metrics']),
        geo: GeoInfo.fromJson(j['geo']),
        rows: (j['rows'] as List).map((e) => PredictionRow.fromJson(e)).toList(),
        families: ((j['families'] ?? {}) as Map)
            .map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
      );
}
