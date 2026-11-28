import 'dart:math';

import 'package:flutter/material.dart';

const normalColor = Color(0xFF3DDC97);
const attackColor = Color(0xFFFF5C5C);

/// Graphique synthétique : répartition Normal / Attack.
class DonutChart extends StatelessWidget {
  final int normal;
  final int attacks;
  const DonutChart({super.key, required this.normal, required this.attacks});

  @override
  Widget build(BuildContext context) {
    final total = normal + attacks;
    final pct = total == 0 ? 0.0 : (attacks * 100 / total);
    return SizedBox(
      width: 170,
      height: 170,
      child: CustomPaint(
        painter: _DonutPainter(normal, attacks),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${pct.toStringAsFixed(1)}%',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const Text('attaques', style: TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final int normal, attacks;
  _DonutPainter(this.normal, this.attacks);

  @override
  void paint(Canvas canvas, Size size) {
    final total = normal + attacks;
    if (total == 0) return;
    final rect = (Offset.zero & size).deflate(12);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22;
    final normalSweep = 2 * pi * normal / total;
    canvas.drawArc(rect, -pi / 2, normalSweep, false, paint..color = normalColor);
    canvas.drawArc(
        rect, -pi / 2 + normalSweep, 2 * pi - normalSweep, false, paint..color = attackColor);
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.normal != normal || old.attacks != attacks;
}
