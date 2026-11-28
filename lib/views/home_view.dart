import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/ids_controller.dart';
import '../models/analysis_result.dart';
import 'donut_chart.dart';
import 'history_view.dart';
import 'theme.dart';
import 'threat_map.dart';

const double _kMaxWidth = 1200;
const int _kPreviewRows = 20; // nombre de lignes affichées dans le tableau

const Map<String, Color> _familyColors = {
  'DoS': Color(0xFFFF5C5C),
  'Probe': Color(0xFFFFB454),
  'R2L': Color(0xFFB07CFF),
  'U2R': Color(0xFFFF7AB6),
};

Color _colorFor(String prediction) =>
    prediction == 'Normal' ? normalColor : (_familyColors[prediction] ?? attackColor);

Color _tint(Color c, [double o = 0.14]) => c.withOpacity(o);

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<IdsController>();
    final auth = context.watch<AuthController>();
    final result = c.result;
    final allRows = c.visibleRows;
    final rows = allRows.take(_kPreviewRows).toList();
    final showGeo = result?.geo.hasIps ?? false;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width > 700;
    final side = width > 600 ? 24.0 : 14.0;

    return Scaffold(
      appBar: _TopBar(auth: auth, c: c, wide: wide),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _kMaxWidth),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, 20, side, 0),
                sliver: SliverToBoxAdapter(child: _ImportPanel(c)),
              ),
              if (result == null && !c.loading)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(side, 16, side, 32),
                  sliver: const SliverToBoxAdapter(child: _EmptyState()),
                ),
              if (result != null) ...[
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(side, 20, side, 0),
                  sliver: SliverToBoxAdapter(child: _Dashboard(result, wide)),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(side, 16, side, 0),
                  sliver: SliverToBoxAdapter(child: ThreatSection(result.geo)),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(side, 24, side, 10),
                  sliver: SliverToBoxAdapter(
                    child: _ResultsHeader(c, result, rows.length, allRows.length),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: side),
                  sliver: SliverToBoxAdapter(
                    child: wide ? _TableHeader(showGeo) : const SizedBox.shrink(),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: side),
                  sliver: rows.isEmpty
                      ? const SliverToBoxAdapter(child: _NoRows())
                      : SliverList.builder(
                          itemCount: rows.length,
                          itemBuilder: (_, i) => wide
                              ? _RowTile(rows[i], showGeo, i)
                              : _CompactRow(rows[i], showGeo),
                        ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 40)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- Barre supérieure ----------
class _TopBar extends StatelessWidget implements PreferredSizeWidget {
  final AuthController auth;
  final IdsController c;
  final bool wide;
  const _TopBar({required this.auth, required this.c, required this.wide});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: kBg,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: 64,
      shape: const Border(bottom: BorderSide(color: kBorder)),
      titleSpacing: 16,
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              gradient: const LinearGradient(
                colors: [kAccent, Color(0xFF8B5CF6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Icon(Icons.shield_outlined, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('IDS NSL-KDD',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              if (wide)
                const Text("Détection d'intrusions réseau",
                    style: TextStyle(fontSize: 11, color: kMuted)),
            ],
          ),
        ],
      ),
      actions: [
        if (wide)
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.fromLTRB(6, 4, 12, 4),
            decoration: BoxDecoration(
              color: kField,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: _tint(kAccent, 0.3),
                  child: Text(
                    auth.displayName.isEmpty ? '?' : auth.displayName[0].toUpperCase(),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 160),
                  child: Text(auth.displayName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: kMuted)),
                ),
              ],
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
        const SizedBox(width: 8),
      ],
    );
  }
}

// ---------- Petits composants ----------
class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String text;
  final Widget? trailing;
  const _SectionTitle(this.icon, this.text, {this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: kAccent),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        if (trailing != null) ...[const Spacer(), trailing!],
      ],
    );
  }
}

// ---------- Import + lancement de la classification ----------
class _ImportPanel extends StatelessWidget {
  final IdsController c;
  const _ImportPanel(this.c);

  @override
  Widget build(BuildContext context) {
    final hasFile = c.fileName != null;
    return Panel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(Icons.rocket_launch_outlined, 'Nouvelle analyse'),
          const SizedBox(height: 16),
          TextFormField(
            initialValue: c.baseUrl,
            onChanged: (v) => c.baseUrl = v,
            decoration: InputDecoration(
              labelText: "Adresse de l'API FastAPI",
              prefixIcon: const Icon(Icons.dns_outlined, size: 20),
              filled: true,
              fillColor: kField,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: kBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: kBorder),
              ),
            ),
          ),
          const SizedBox(height: 14),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: c.loading ? null : c.pickFile,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                color: hasFile ? _tint(normalColor, 0.07) : kField,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: hasFile ? _tint(normalColor, 0.5) : kBorder,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    hasFile ? Icons.check_circle : Icons.upload_file,
                    color: hasFile ? normalColor : kMuted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasFile ? c.fileName! : 'Importer un fichier CSV',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hasFile
                              ? 'Cliquer pour changer de fichier'
                              : 'Formats acceptés : .csv, .txt',
                          style: const TextStyle(fontSize: 12, color: kMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: (c.hasFile && !c.loading) ? c.analyze : null,
              icon: c.loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.play_arrow_rounded),
              label: Text(c.loading ? 'Analyse en cours…' : 'Lancer la classification'),
            ),
          ),
          if (c.loading) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: const LinearProgressIndicator(minHeight: 4),
            ),
          ],
          if (c.error != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _tint(attackColor, 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _tint(attackColor, 0.4)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline, color: attackColor, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(c.error!, style: const TextStyle(color: attackColor)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: _tint(kAccent, 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.insights_outlined, size: 30, color: kAccent),
            ),
            const SizedBox(height: 16),
            const Text('Aucune analyse pour le moment',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text(
              'Importez un CSV puis lancez la classification pour voir le tableau de bord, les métriques et l\'origine des menaces.',
              textAlign: TextAlign.center,
              style: TextStyle(color: kMuted),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Tableau de bord ----------
class _Dashboard extends StatelessWidget {
  final AnalysisResult r;
  final bool wide;
  const _Dashboard(this.r, this.wide);

  @override
  Widget build(BuildContext context) {
    final cards = [
      _StatCard('Connexions', r.total, r.total, kAccent, Icons.lan_outlined),
      _StatCard('Normales', r.normal, r.total, normalColor, Icons.verified_user_outlined),
      _StatCard('Attaques', r.attacks, r.total, attackColor, Icons.gpp_bad_outlined),
    ];

    final chart = Panel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(Icons.donut_large_outlined, 'Répartition'),
          const SizedBox(height: 16),
          Center(child: DonutChart(normal: r.normal, attacks: r.attacks)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              _Legend('Normal', normalColor),
              SizedBox(width: 20),
              _Legend('Attack', attackColor),
            ],
          ),
          if (r.families.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(color: kBorder, height: 1),
            const SizedBox(height: 12),
            const Text("Types d'attaques",
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in r.families.entries.where((e) => e.key != 'Normal'))
                  _Badge('${e.key} · ${e.value}', _colorFor(e.key)),
              ],
            ),
          ],
        ],
      ),
    );

    final metrics = r.metrics == null ? null : _MetricsBox(r.metrics!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (wide)
          Row(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 14),
                Expanded(child: cards[i]),
              ],
            ],
          )
        else
          Column(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                cards[i],
              ],
            ],
          ),
        const SizedBox(height: 14),
        if (wide && metrics != null)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 4, child: chart),
              const SizedBox(width: 14),
              Expanded(flex: 7, child: metrics),
            ],
          )
        else ...[
          chart,
          if (metrics != null) ...[const SizedBox(height: 14), metrics],
        ],
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  final String label;
  final Color color;
  const _Legend(this.label, this.color);

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12, color: kMuted)),
        ],
      );
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final int total;
  final Color color;
  final IconData icon;
  const _StatCard(this.label, this.value, this.total, this.color, this.icon);

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0.0 : value / total;
    return Panel(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _tint(color),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: kMuted, fontSize: 13)),
                const SizedBox(height: 2),
                Text('$value',
                    style: TextStyle(
                        fontSize: 28,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        color: color)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 4,
                    backgroundColor: _tint(color, 0.12),
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text('${(pct * 100).toStringAsFixed(1)}%',
              style: const TextStyle(color: kMuted, fontSize: 12)),
        ],
      ),
    );
  }
}

class _MetricsBox extends StatelessWidget {
  final Metrics m;
  const _MetricsBox(this.m);

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(Icons.speed_outlined, 'Métriques du modèle'),
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, box) {
            final two = box.maxWidth < 420;
            final tiles = [
              _MetricTile('Accuracy', m.accuracy),
              _MetricTile('Precision', m.precision),
              _MetricTile('Recall', m.recall),
              _MetricTile('F1-score', m.f1),
            ];
            return GridView.count(
              crossAxisCount: two ? 2 : 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: two ? 1.9 : 1.5,
              children: tiles,
            );
          }),
          const SizedBox(height: 20),
          const Text('Matrice de confusion',
              style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          _ConfusionMatrix(m),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final double value;
  const _MetricTile(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kField,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: kMuted, fontSize: 12)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('${(value * 100).toStringAsFixed(2)} %',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: value.clamp(0.0, 1.0),
              minHeight: 3,
              backgroundColor: Colors.white10,
              valueColor: const AlwaysStoppedAnimation(kAccent),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfusionMatrix extends StatelessWidget {
  final Metrics m;
  const _ConfusionMatrix(this.m);

  Widget _head(String t) => Expanded(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(t, style: const TextStyle(fontSize: 11, color: kMuted)),
          ),
        ),
      );

  Widget _label(String t) => SizedBox(
        width: 72,
        child: Text(t, style: const TextStyle(fontSize: 11, color: kMuted)),
      );

  Widget _cell(int v, String sub, Color color, {bool good = false}) => Expanded(
        child: Container(
          margin: const EdgeInsets.all(3),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: _tint(color, good ? 0.14 : 0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _tint(color, 0.35)),
          ),
          child: Column(
            children: [
              Text('$v',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800, color: color)),
              const SizedBox(height: 2),
              Text(sub,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 10, color: kMuted)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    const warn = Color(0xFFFFB454);
    return Column(
      children: [
        Row(children: [
          const SizedBox(width: 72),
          _head('Prédit Normal'),
          _head('Prédit Attack'),
        ]),
        Row(children: [
          _label('Réel\nNormal'),
          _cell(m.tn, 'vrais négatifs', normalColor, good: true),
          _cell(m.fp, 'faux positifs', warn),
        ]),
        Row(children: [
          _label('Réel\nAttack'),
          _cell(m.fn, 'faux négatifs', warn),
          _cell(m.tp, 'vrais positifs', normalColor, good: true),
        ]),
      ],
    );
  }
}

// ---------- Résultats ligne par ligne ----------
class _ResultsHeader extends StatelessWidget {
  final IdsController c;
  final AnalysisResult result;
  final int shown;
  final int matching;
  const _ResultsHeader(this.c, this.result, this.shown, this.matching);

  @override
  Widget build(BuildContext context) {
    final filters = [
      'Tous',
      'Normal',
      'Attack',
      if (result.families.isNotEmpty)
        for (final f in ['DoS', 'Probe', 'R2L', 'U2R']) f,
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Icon(Icons.table_rows_outlined, size: 18, color: kAccent),
        const Text('Résultats',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        Text(
          matching > shown
              ? '$shown premières lignes sur $matching'
              : '$shown ligne(s)',
          style: const TextStyle(color: kMuted, fontSize: 12),
        ),
        const SizedBox(width: 8),
        for (final f in filters)
          ChoiceChip(
            label: Text(f),
            selected: c.filter == f,
            showCheckmark: false,
            selectedColor:
                _tint(f == 'Tous' ? kAccent : (f == 'Attack' ? attackColor : _colorFor(f)), 0.25),
            side: const BorderSide(color: kBorder),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            onSelected: (_) => c.setFilter(f),
          ),
      ],
    );
  }
}

class _NoRows extends StatelessWidget {
  const _NoRows();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Text('Aucun résultat pour ce filtre.',
              style: TextStyle(color: kMuted)),
        ),
      );
}

// colonnes : #, proto, service, flag, binaire, type d'attaque, proba, [ip, lieu]
List<int> _flex(bool geo) => geo ? [1, 1, 2, 1, 2, 2, 2, 3, 3] : [1, 1, 2, 1, 2, 2, 2];

class _TableHeader extends StatelessWidget {
  final bool geo;
  const _TableHeader(this.geo);

  @override
  Widget build(BuildContext context) {
    final titles = [
      '#', 'PROTO', 'SERVICE', 'FLAG', 'BINAIRE', 'TYPE D\'ATTAQUE', 'PROBA',
      if (geo) 'IP',
      if (geo) 'ORIGINE',
    ];
    final flex = _flex(geo);
    return Container(
      decoration: const BoxDecoration(
        color: kPanel,
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
        border: Border(
          top: BorderSide(color: kBorder),
          left: BorderSide(color: kBorder),
          right: BorderSide(color: kBorder),
          bottom: BorderSide(color: kBorder),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        for (var i = 0; i < titles.length; i++)
          Expanded(
            flex: flex[i],
            child: Text(titles[i],
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 11,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                    color: kMuted)),
          ),
      ]),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final Color color;
  const _Badge(this.text, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: _tint(color),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(text,
                style: TextStyle(
                    color: color, fontSize: 12, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _RowTile extends StatelessWidget {
  final PredictionRow row;
  final bool geo;
  final int index;
  const _RowTile(this.row, this.geo, this.index);

  @override
  Widget build(BuildContext context) {
    final color = row.isAttack ? attackColor : normalColor;
    final flex = _flex(geo);
    final cells = <Widget>[
      Text('${row.id}', style: const TextStyle(color: kMuted)),
      Text(row.protocol),
      Text(row.service),
      Text(row.flag),
      // Colonne 1 : choix binaire (Normal / Attack)
      Align(
        alignment: Alignment.centerLeft,
        child: _Badge(row.prediction, row.isAttack ? attackColor : normalColor),
      ),
      // Colonne 2 : type d'attaque (modèle 5 classes)
      Align(
        alignment: Alignment.centerLeft,
        child: row.attackType == null
            ? const Text('—', style: TextStyle(color: kMuted))
            : _Badge(row.attackType!, _colorFor(row.attackType!)),
      ),
      Row(children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: row.probability.clamp(0.0, 1.0),
              minHeight: 4,
              backgroundColor: Colors.white10,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text('${(row.probability * 100).toStringAsFixed(1)}%',
            style: const TextStyle(fontSize: 12)),
      ]),
      if (geo) Text(row.ip ?? '-', style: const TextStyle(color: kMuted)),
      if (geo) Text(row.place),
    ];
    return Container(
      decoration: BoxDecoration(
        color: index.isEven ? kPanel : _tint(kPanel, 0.55),
        border: const Border(
          left: BorderSide(color: kBorder),
          right: BorderSide(color: kBorder),
          bottom: BorderSide(color: kBorder, width: 0.5),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: Row(children: [
        for (var i = 0; i < cells.length; i++)
          Expanded(
            flex: flex[i],
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: DefaultTextStyle.merge(
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
                child: cells[i],
              ),
            ),
          ),
      ]),
    );
  }
}

/// Version mobile : une carte par ligne.
class _CompactRow extends StatelessWidget {
  final PredictionRow row;
  final bool geo;
  const _CompactRow(this.row, this.geo);

  @override
  Widget build(BuildContext context) {
    final color = row.isAttack ? attackColor : normalColor;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kPanel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('#${row.id}', style: const TextStyle(color: kMuted, fontSize: 12)),
              const SizedBox(width: 10),
              _Badge(row.prediction, color),
              if (row.attackType != null) ...[
                const SizedBox(width: 6),
                _Badge(row.attackType!, _colorFor(row.attackType!)),
              ],
              const Spacer(),
              Text('${(row.probability * 100).toStringAsFixed(1)} %',
                  style: TextStyle(color: color, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          Text('${row.protocol} · ${row.service} · ${row.flag}',
              style: const TextStyle(fontSize: 13)),
          if (geo) ...[
            const SizedBox(height: 4),
            Text('${row.ip ?? '-'} — ${row.place}',
                style: const TextStyle(fontSize: 12, color: kMuted)),
          ],
        ],
      ),
    );
  }
}
