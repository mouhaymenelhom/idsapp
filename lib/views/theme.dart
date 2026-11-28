import 'package:flutter/material.dart';

const kBg = Color(0xFF0B0D12);
const kPanel = Color(0xFF12151C);
const kField = Color(0xFF1A1D26);
const kBorder = Color(0xFF2A2E3A);
const kMuted = Color(0xFF8A90A0);
const kAccent = Color(0xFF4F6BED);

ThemeData buildTheme() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorSchemeSeed: kAccent,
      scaffoldBackgroundColor: kBg,
    );

/// Carte sombre aux bords arrondis (même style que la maquette).
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: kPanel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: child,
    );
  }
}
