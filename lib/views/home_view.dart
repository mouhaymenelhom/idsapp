import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/ids_controller.dart';
import '../models/analysis_result.dart';
import 'donut_chart.dart';
import 'history_view.dart';
import 'theme.dart';
import 'threat_map.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<IdsController>();
    final auth = context.watch<AuthController>();
    final result = c.result;
    final rows = c.visibleRows;
    final showGeo = result?.geo.hasIps ?? false;
    final wide = MediaQuery.sizeOf(context).width > 600;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: kBg,
        title: const Text('IDS NSL-KDD'),
        actions: [
          if (wide)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(auth.displayName, style: const TextStyle(color: kMuted)),
              ),
            ),
          IconButton(
            tooltip: 'Historique',
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const HistoryView())),
          ),
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: () {
              c.reset();
              auth.signOut();
            },
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(child: _ImportPanel(c)),
          ),
          if (result != null) ...[
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(child: _Dashboard(result)),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: SliverToBoxAdapter(child: ThreatSection(result.geo)),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              sliver: SliverToBoxAdapter(child: _FilterBar(c)),
            ),
            SliverToBoxAdapter(child: _TableHeader(showGeo)),
            SliverList.builder(
              itemCount: rows.length,
              itemBuilder: (_, i) => _RowTile(rows[i], showGeo),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------- Import + lancement de la classification ----------
class _ImportPanel extends StatelessWidget {
  final IdsController c;
  const _ImportPanel(this.c);

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            initialValue: c.baseUrl,
            onChanged: (v) => c.baseUrl = v,
            decoration: const InputDecoration(
              labelText: "Adresse de l'API FastAPI",
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: c.loading ? null : c.pickFile,
                icon: const Icon(Icons.upload_file),
                label: const Text('Importer un CSV'),
              ),
              FilledButton.icon(
                onPressed: (c.hasFile && !c.loading) ? c.analyze : null,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Lancer la classification'),
              ),
              if (c.fileName != null) Text(c.fileName!),
            ],
          ),
          if (c.loading) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (c.error != null) ...[
            const SizedBox(height: 12),
            Text(c.error!, style: const TextStyle(color: attackColor)),
          ],
        ],
      ),
    );
  }
}

// ---------- Tableau de bord ----------
class _Dashboard extends StatelessWidget {
  final AnalysisResult r;
  const _Dashboard(this.r);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _StatCard('Connexions', r.total, Colors.indigoAccent)),
            const SizedBox(width: 12),
            Expanded(child: _StatCard('Normales', r.normal, normalColor)),
            const SizedBox(width: 12),
            Expanded(child: _StatCard('Attaques', r.attacks, attackColor)),
          ],
        ),
        const SizedBox(height: 12),
        Panel(
          padding: const EdgeInsets.all(20),
          child: Wrap(
            spacing: 32,
            runSpacing: 16,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DonutChart(normal: r.normal, attacks: r.attacks),
              if (r.metrics != null) _MetricsBox(r.metrics!),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _StatCard(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: kMuted)),
          const SizedBox(height: 6),
          Text('$value',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}

class _MetricsBox extends StatelessWidget {
  final Metrics m;
  const _MetricsBox(this.m);

  String _p(double v) => '${(v * 100).toStringAsFixed(2)} %';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Métriques', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text('Accuracy : ${_p(m.accuracy)}'),
        Text('Precision : ${_p(m.precision)}'),
        Text('Recall : ${_p(m.recall)}'),
        Text('F1-score : ${_p(m.f1)}'),
        const SizedBox(height: 8),
        const Text('Matrice de confusion', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          border: TableBorder.all(color: kBorder),
          children: [
            const TableRow(children: [_Cell(''), _Cell('Prédit Normal'), _Cell('Prédit Attack')]),
            TableRow(children: [
              const _Cell('Réel Normal'),
              _Cell('${m.tn}'),
              _Cell('${m.fp} (faux positifs)'),
            ]),
            TableRow(children: [
              const _Cell('Réel Attack'),
              _Cell('${m.fn} (faux négatifs)'),
              _Cell('${m.tp}'),
            ]),
          ],
        ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  final String text;
  const _Cell(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(6),
        child: Text(text, style: const TextStyle(fontSize: 12)),
      );
}

// ---------- Résultats ligne par ligne ----------
class _FilterBar extends StatelessWidget {
  final IdsController c;
  const _FilterBar(this.c);

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text('Résultats :', style: TextStyle(fontWeight: FontWeight.bold)),
        for (final f in ['Tous', 'Normal', 'Attack'])
          ChoiceChip(
            label: Text(f),
            selected: c.filter == f,
            onSelected: (_) => c.setFilter(f),
          ),
      ],
    );
  }
}

// largeurs relatives des colonnes : #, proto, service, flag, prédiction, proba, [ip, lieu]
List<int> _flex(bool geo) => geo ? [1, 1, 2, 1, 2, 2, 3, 3] : [1, 1, 2, 1, 2, 2];

class _TableHeader extends StatelessWidget {
  final bool geo;
  const _TableHeader(this.geo);

  @override
  Widget build(BuildContext context) {
    final titles = ['#', 'Proto', 'Service', 'Flag', 'Prédiction', 'Proba', if (geo) 'IP', if (geo) 'Origine'];
    final flex = _flex(geo);
    return Container(
      color: Colors.white10,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(children: [
        for (var i = 0; i < titles.length; i++)
          Expanded(
            flex: flex[i],
            child: Text(titles[i],
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
      ]),
    );
  }
}

class _RowTile extends StatelessWidget {
  final PredictionRow row;
  final bool geo;
  const _RowTile(this.row, this.geo);

  @override
  Widget build(BuildContext context) {
    final color = row.isAttack ? attackColor : normalColor;
    final values = [
      '${row.id}',
      row.protocol,
      row.service,
      row.flag,
      row.prediction,
      '${(row.probability * 100).toStringAsFixed(1)} %',
      if (geo) row.ip ?? '-',
      if (geo) row.place,
    ];
    final flex = _flex(geo);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(children: [
        for (var i = 0; i < values.length; i++)
          Expanded(
            flex: flex[i],
            child: Text(
              values[i],
              overflow: TextOverflow.ellipsis,
              style: i == 4 ? TextStyle(color: color, fontWeight: FontWeight.bold) : null,
            ),
          ),
      ]),
    );
  }
}
