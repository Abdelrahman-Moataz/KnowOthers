// lib/pages/auth_widgets.dart
// Shared look for the login, sign-up and reset pages.
import 'dart:math' as math;
import 'package:flutter/material.dart';

const kBrandA = Color(0xFF4F46E5);
const kBrandB = Color(0xFF06B6D4);

class AuthShell extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool showBack;
  const AuthShell({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.showBack = false,
  });

  @override
  State<AuthShell> createState() => _AuthShellState();
}

class _AuthShellState extends State<AuthShell> with TickerProviderStateMixin {
  late final AnimationController _bg =
      AnimationController(vsync: this, duration: const Duration(seconds: 14))
        ..repeat();
  late final AnimationController _in =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
        ..forward();

  @override
  void dispose() {
    _bg.dispose();
    _in.dispose();
    super.dispose();
  }

  Widget _bubble(double t, double phase, double size, double x, double y, double op) {
    final dx = math.sin((t + phase) * 2 * math.pi) * 18;
    final dy = math.cos((t + phase) * 2 * math.pi) * 22;
    return Positioned(
      left: x + dx,
      top: y + dy,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(op),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final fade = CurvedAnimation(parent: _in, curve: Curves.easeOut);
    final slide = Tween<Offset>(begin: const Offset(0, .08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _in, curve: Curves.easeOutCubic));
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [kBrandA, Color(0xFF7C3AED), kBrandB],
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _bg,
            builder: (_, __) => Stack(children: [
              _bubble(_bg.value, 0.0, 180, -50, size.height * .06, .10),
              _bubble(_bg.value, 0.3, 120, size.width * .72, size.height * .16, .12),
              _bubble(_bg.value, 0.6, 220, size.width * .5, size.height * .72, .08),
              _bubble(_bg.value, 0.8, 90, size.width * .06, size.height * .66, .12),
            ]),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: FadeTransition(
                    opacity: fade,
                    child: SlideTransition(
                      position: slide,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const _Logo(),
                          const SizedBox(height: 14),
                          Text(widget.title,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: .3)),
                          const SizedBox(height: 6),
                          Text(widget.subtitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.white.withOpacity(.88),
                                  fontSize: 15)),
                          const SizedBox(height: 22),
                          Card(
                            elevation: 12,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24)),
                            child: Padding(
                              padding: const EdgeInsets.all(22),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: widget.children,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (widget.showBack)
            SafeArea(
              child: IconButton(
                color: Colors.white,
                icon: const Icon(Icons.arrow_back_ios_new),
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
        ],
      ),
    );
  }
}

class _Logo extends StatefulWidget {
  const _Logo();
  @override
  State<_Logo> createState() => _LogoState();
}

class _LogoState extends State<_Logo> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 3))
        ..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final s = 1 + _c.value * .06;
        return Transform.scale(
          scale: s,
          child: Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(.22),
                    blurRadius: 18 + _c.value * 8,
                    offset: const Offset(0, 8))
              ],
            ),
            child: Stack(alignment: Alignment.center, children: const [
              Icon(Icons.groups_rounded, size: 52, color: kBrandA),
              Positioned(
                  right: 20,
                  top: 18,
                  child: Icon(Icons.star_rounded, size: 22, color: Color(0xFFF59E0B))),
            ]),
          ),
        );
      },
    );
  }
}

InputDecoration authField(String label, IconData icon) => InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    );

class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  const GradientButton(
      {super.key, required this.label, this.onPressed, this.loading = false});
  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed == null ? .6 : 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: loading ? null : onPressed,
        child: Ink(
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(colors: [kBrandA, Color(0xFF7C3AED)]),
          ),
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white))
                : Text(label,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700)),
          ),
        ),
      ),
    );
  }
}

/// The multicolour Google "G".
class GoogleG extends StatelessWidget {
  final double size;
  const GoogleG({super.key, this.size = 22});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _GPainter());
}

class _GPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final stroke = w * .2;
    final r = Rect.fromCircle(center: Offset(w / 2, w / 2), radius: w / 2 - stroke / 2);
    Paint p(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    const d = math.pi / 180;
    canvas.drawArc(r, -45 * d, -90 * d, false, p(const Color(0xFFEA4335)));
    canvas.drawArc(r, -135 * d, -90 * d, false, p(const Color(0xFFFBBC05)));
    canvas.drawArc(r, 135 * d, 90 * d, false, p(const Color(0xFF34A853)));
    canvas.drawArc(r, 45 * d, 90 * d, false, p(const Color(0xFF4285F4)));
    final bar = Paint()..color = const Color(0xFF4285F4);
    canvas.drawRect(Rect.fromLTWH(w / 2, w / 2 - stroke / 2, w / 2 - 0.5, stroke), bar);
  }

  @override
  bool shouldRepaint(_) => false;
}
