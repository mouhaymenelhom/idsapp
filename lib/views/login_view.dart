import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import 'theme.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidden = true;
  bool _accepted = false;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 900;
    final height = math.max(420.0, math.min(740.0, size.height - 32));

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF5B8DD6), Color(0xFF2B3A67), Color(0xFF14171F)],
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Container(
              height: height,
              padding: EdgeInsets.all(wide ? 24 : 8),
              decoration: BoxDecoration(
                color: const Color(0xFF0F1218),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: kBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _buildForm(auth)),
                  if (wide) const SizedBox(width: 24),
                  if (wide) const Expanded(child: _HeroPanel()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(AuthController auth) {
    final reg = auth.registering;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Logo(),
              const SizedBox(height: 36),
              Text(reg ? 'Créer un compte' : 'Connexion',
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                children: [
                  Text(reg ? 'Déjà un compte ? ' : 'Pas encore de compte ? ',
                      style: const TextStyle(color: kMuted)),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: auth.toggleMode,
                      child: Text(reg ? 'Se connecter' : 'Créer un compte',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              if (reg) ...[
                Row(children: [
                  Expanded(child: _Field(controller: _first, label: 'Prénom')),
                  const SizedBox(width: 12),
                  Expanded(child: _Field(controller: _last, label: 'Nom')),
                ]),
                const SizedBox(height: 14),
              ],
              _Field(controller: _email, label: 'E-mail', type: TextInputType.emailAddress),
              const SizedBox(height: 14),
              _Field(
                controller: _password,
                label: 'Mot de passe',
                obscure: _hidden,
                suffix: IconButton(
                  icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 20, color: kMuted),
                  onPressed: () => setState(() => _hidden = !_hidden),
                ),
              ),
              if (reg) ...[
                const SizedBox(height: 10),
                Row(children: [
                  Checkbox(
                    value: _accepted,
                    onChanged: (v) => setState(() => _accepted = v ?? false),
                  ),
                  const Expanded(
                    child: Text("J'accepte les conditions d'utilisation et la politique de confidentialité",
                        style: TextStyle(fontSize: 12, color: kMuted)),
                  ),
                ]),
              ],
              if (auth.error != null) ...[
                const SizedBox(height: 10),
                Text(auth.error!, style: const TextStyle(color: Color(0xFFFF6B6B))),
              ],
              const SizedBox(height: 18),
              _GradientButton(
                label: reg ? 'Créer le compte' : 'Se connecter',
                loading: auth.loading,
                onTap: () => auth.submit(
                  first: _first.text,
                  last: _last.text,
                  email: _email.text,
                  password: _password.text,
                  accepted: _accepted,
                ),
              ),
              const SizedBox(height: 14),
              const Row(children: [
                Expanded(child: Divider(color: kBorder)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text('ou', style: TextStyle(color: kMuted)),
                ),
                Expanded(child: Divider(color: kBorder)),
              ]),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: auth.loading ? null : auth.google,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: kField,
                    side: const BorderSide(color: kBorder),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Text('G',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFFEA4335))),
                  label: const Text('Continuer avec Google'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool obscure;
  final Widget? suffix;
  final TextInputType? type;

  const _Field({
    required this.controller,
    required this.label,
    this.obscure = false,
    this.suffix,
    this.type,
  });

  OutlineInputBorder _border(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: c),
      );

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: type,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: kField,
        suffixIcon: suffix,
        border: _border(kBorder),
        enabledBorder: _border(kBorder),
        focusedBorder: _border(kAccent),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6C7BFF), Color(0xFF3F4FD9)],
        ),
      ),
      child: const Icon(Icons.shield, color: Colors.white),
    );
  }
}

class _GradientButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback onTap;
  const _GradientButton({required this.label, required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        height: 50,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: const LinearGradient(
            colors: [Color(0xFF3F5BDB), Color(0xFF8E9CF5), Color(0xFF3F5BDB)],
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: loading ? null : onTap,
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : Text(label,
                    style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white)),
          ),
        ),
      ),
    );
  }
}

/// Panneau décoratif de droite (faisceau lumineux + hexagones).
class _HeroPanel extends StatelessWidget {
  const _HeroPanel();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0C0E13),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: kBorder),
        ),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _HeroPainter())),
            Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 120),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: kField,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: kBorder),
                    ),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.shield_outlined, size: 16, color: kMuted),
                      SizedBox(width: 8),
                      Text("Détection d'intrusions par IA",
                          style: TextStyle(fontSize: 12, color: kMuted)),
                    ]),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Surveillez chaque connexion de votre réseau !',
                    style: TextStyle(
                      fontSize: 30,
                      height: 1.2,
                      fontFamily: 'Georgia',
                      fontFamilyFallback: ['Times New Roman', 'serif'],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    "Repérez les attaques et l'origine des menaces en quelques secondes.",
                    style: TextStyle(color: kMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // faisceau lumineux en haut
    final glow = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x885B6CF0), Color(0x00000000)],
      ).createShader(Rect.fromCircle(center: Offset(size.width / 2, 0), radius: size.width * 0.6));
    canvas.drawRect(Offset.zero & size, glow);

    // hexagones en bas
    const hexes = [
      [0.05, 0.80, 0.14],
      [0.30, 0.93, 0.12],
      [0.52, 0.82, 0.10],
      [0.74, 0.86, 0.13],
      [0.97, 0.78, 0.12],
      [0.18, 1.02, 0.10],
      [0.86, 1.03, 0.14],
    ];
    final fill = Paint()..color = const Color(0xFF171A22);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = kBorder;
    for (final h in hexes) {
      final path = _hex(Offset(size.width * h[0], size.height * h[1]), size.width * h[2]);
      canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
    }
  }

  Path _hex(Offset c, double r) {
    final p = Path();
    for (var i = 0; i < 6; i++) {
      final a = math.pi / 3 * i + math.pi / 6;
      final pt = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    p.close();
    return p;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
