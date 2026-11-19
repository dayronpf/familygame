import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../brand.dart';
import '../settings/app_settings.dart';
import '../ui/night_background.dart';
import '../ui/palette.dart';
import '../ui/splash_page.dart';
import 'access.dart';
import 'my_plan_page.dart' show shortDate;

/// La bienvenida al terminar de comprar: las gracias, una lluvia de estrellas y confeti sobre el libro de cuentos que
/// se abre, qué tienen ahora y, si es una prueba, cuándo termina (y que avisamos antes). Un solo botón: a leer.
class WelcomePremiumPage extends StatefulWidget {
  const WelcomePremiumPage({super.key, this.sound, this.animate = true});

  /// La música de la bienvenida (en las pruebas no suena).
  final SplashSound? sound;

  /// Las pruebas paran la animación en bucle.
  final bool animate;

  @override
  State<WelcomePremiumPage> createState() => _WelcomePremiumPageState();
}

class _WelcomePremiumPageState extends State<WelcomePremiumPage>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600));
  late final AnimationController _loop =
      AnimationController(vsync: this, duration: const Duration(seconds: 6));

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _intro.forward();
      _loop.repeat();
    } else {
      _intro.value = 1;
    }
    widget.sound?.play();
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = SettingsScope.maybeOf(context)?.child.heroName;
    final e = AccessScope.of(context).entitlement;
    final until = e.expiresAt;
    final reveal = CurvedAnimation(
        parent: _intro, curve: const Interval(0.45, 1, curve: Curves.easeOut));
    return Scaffold(
      body: NightBackground(
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: Listenable.merge([_intro, _loop]),
                  builder: (_, __) => CustomPaint(
                    painter:
                        _ConfettiPainter(intro: _intro.value, t: _loop.value),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                children: [
                  SizedBox(
                    height: 240,
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_intro, _loop]),
                      builder: (_, __) => CustomPaint(
                        painter: StorybookPainter(
                            intro: _intro.value, t: _loop.value),
                      ),
                    ),
                  ),
                  FadeTransition(
                    opacity: reveal,
                    child: SlideTransition(
                      position:
                          Tween(begin: const Offset(0, 0.15), end: Offset.zero)
                              .animate(reveal),
                      child: Column(
                        children: [
                          Text(
                            '¡Gracias por sumarte!',
                            key: const Key('welcome-premium'),
                            textAlign: TextAlign.center,
                            style: text.headlineMedium!.copyWith(
                                fontWeight: FontWeight.w800,
                                color: Palette.cream),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            name == null
                                ? 'Ya tienen todos los cuentos de $appName. Que sean muchas noches bonitas juntos.'
                                : 'Ya tienen todos los cuentos de $appName. Que $name disfrute muchas noches bonitas con ustedes.',
                            textAlign: TextAlign.center,
                            style: text.titleMedium!.copyWith(
                                color: Palette.mutedText, height: 1.4),
                          ),
                          const SizedBox(height: 22),
                          const _Perk(
                              icon: Icons.auto_stories,
                              text:
                                  'Todos los cuentos, con sus dibujos y su voz'),
                          const _Perk(
                              icon: Icons.new_releases_outlined,
                              text: 'Los cuentos nuevos, en cuanto lleguen'),
                          const _Perk(
                              icon: Icons.mic_none,
                              text: 'Grabar cuentos con la voz de la familia'),
                          if (e.trial && until != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              key: const Key('welcome-trial-note'),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Palette.card,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                'Tu prueba gratis termina el ${shortDate(until)}. Te avisamos 2 días antes. '
                                'Puedes verla en «Mi plan» y cancelarla cuando quieras en $storeName.',
                                textAlign: TextAlign.center,
                                style: text.bodyMedium,
                              ),
                            ),
                          ],
                          const SizedBox(height: 26),
                          SizedBox(
                            width: double.infinity,
                            height: 60,
                            child: FilledButton.icon(
                              key: const Key('welcome-start'),
                              onPressed: () =>
                                  Navigator.of(context).maybePop(true),
                              style: FilledButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30)),
                                textStyle: text.titleLarge!
                                    .copyWith(fontWeight: FontWeight.w800),
                              ),
                              icon: const Icon(Icons.nightlight_round),
                              label: const Text('Empezar a leer'),
                            ),
                          ),
                        ],
                      ),
                    ),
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

class _Perk extends StatelessWidget {
  const _Perk({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                  color: Palette.amber, shape: BoxShape.circle),
              child: Icon(icon, size: 19, color: const Color(0xFF2A1A05)),
            ),
            const SizedBox(width: 12),
            Expanded(
                child:
                    Text(text, style: Theme.of(context).textTheme.bodyLarge)),
          ],
        ),
      );
}

/// Confeti y estrellitas de colores que caen meciéndose (una lluvia al principio que luego sigue suave).
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.intro, required this.t});

  final double intro;
  final double t;

  static const _colors = [
    Color(0xFFFFD166),
    Color(0xFFFF8FB1),
    Color(0xFF6FE3D0),
    Color(0xFF8E7CFF),
    Color(0xFFFFF4DC),
    Color(0xFFFF9F5A),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    // Al principio llueve mucho; después quedan pocas, cayendo despacio
    final count = 70;
    final burst = (1 - intro).clamp(0.0, 1.0);
    for (var i = 0; i < count; i++) {
      final x0 = rnd.nextDouble();
      final speed = 0.35 + rnd.nextDouble() * 0.65;
      final phase = rnd.nextDouble();
      final sizeF = 4 + rnd.nextDouble() * 6;
      final color = _colors[i % _colors.length];
      final star = i % 4 == 0;
      // Las de la lluvia inicial caen desde arriba con la entrada; las de siempre, en bucle
      final keep = i % 3 == 0;
      if (!keep && intro >= 1) continue;
      final p = keep
          ? (t * speed + phase) % 1.0
          : (intro * (1 + speed) - phase * 0.4);
      if (p < 0 || p > 1.1) continue;
      final y = -20 + p * (size.height + 40);
      final x = x0 * size.width + math.sin((p * 6 + phase) * math.pi) * 18;
      final alpha = keep ? 0.55 : (0.9 * (0.3 + burst));
      final paint = Paint()..color = color.withValues(alpha: alpha.clamp(0, 1));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate((p * 4 + phase) * math.pi);
      if (star) {
        canvas.drawPath(_star(sizeF * 0.9), paint);
      } else {
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(
                    center: Offset.zero, width: sizeF, height: sizeF * 0.55),
                const Radius.circular(1.5)),
            paint);
      }
      canvas.restore();
    }
  }

  Path _star(double r) {
    final path = Path();
    for (var k = 0; k < 10; k++) {
      final rr = k.isEven ? r : r * 0.45;
      final a = -math.pi / 2 + k * math.pi / 5;
      final pt = Offset(math.cos(a) * rr, math.sin(a) * rr);
      k == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.intro != intro || old.t != t;
}
