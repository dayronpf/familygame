import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:caldero_rig/caldero_rig.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import 'rig_renderer.dart';

/// Capa de fondo compilada. Sus formas estáticas se graban una sola vez como imagen reproducible.
class CompiledLayer {
  CompiledLayer(RigNode layer, Map<String, SceneGradient> gradients)
      : node = CompiledNode.compile(layer, const {}, gradients) {
    final recorder = ui.PictureRecorder();
    node.drawShapes(Canvas(recorder), 1);
    picture = recorder.endRecording();
  }

  final CompiledNode node;
  late final ui.Picture picture;
}

/// Escena compilada: capas y degradados listos.
class CompiledScene {
  CompiledScene(this.scene)
      : layers = [
          for (final l in scene.layers) CompiledLayer(l, scene.gradients)
        ];

  final Scene scene;
  final List<CompiledLayer> layers;
}

/// Un personaje (o un objeto de la trama) en pantalla.
class ActorInstance {
  ActorInstance({
    required this.rig,
    required this.clip,
    required this.x,
    required this.y,
    required this.scale,
    this.phase = 0,
    this.shadow = true,
    this.front = false,
    this.emissive = false,
    this.walk,
    this.enterFrom = 0,
    this.t0 = 0,
    this.rotation = 0,
    this.flip = false,
  });

  final CompiledRig rig;

  /// Dibujado en espejo (un animal de perfil que tiene que mirar hacia el otro lado).
  final bool flip;
  final Clip clip;
  final double x, y, scale, phase;

  /// Dibuja la sombra en el suelo (los personajes sí; los objetos colgados, no).
  final bool shadow;

  /// Objeto que se dibuja por delante de los personajes.
  final bool front;

  /// Objeto que emite luz: se dibuja encima del tinte de la escena (una linterna encendida).
  final bool emissive;

  /// Entrada: el personaje llega caminando desde [enterFrom] unidades de distancia (0 = ya está).
  final Clip? walk;
  final double enterFrom;
  final double t0;

  /// Giro sobre los pies en grados (−90: tumbado, la cabeza a la izquierda).
  final double rotation;

  /// La misma figura desplazada a [nx] (el modo holograma junta a los personajes hacia el centro).
  ActorInstance withX(double nx) => ActorInstance(
        rig: rig,
        clip: clip,
        x: nx,
        y: y,
        scale: scale,
        phase: phase,
        shadow: shadow,
        front: front,
        emissive: emissive,
        walk: walk,
        enterFrom: enterFrom,
        t0: t0,
        rotation: rotation,
        flip: flip,
      );

  /// La misma figura mirando hacia el otro lado.
  ActorInstance flipped(bool f) => f == flip
      ? this
      : ActorInstance(
          rig: rig,
          clip: clip,
          x: x,
          y: y,
          scale: scale,
          phase: phase,
          shadow: shadow,
          front: front,
          emissive: emissive,
          walk: walk,
          enterFrom: enterFrom,
          t0: t0,
          rotation: rotation,
          flip: f,
        );

  ActorInstance entering({
    required double t0,
    required Clip? walk,
    required double from,
  }) =>
      ActorInstance(
        rig: rig,
        clip: clip,
        x: x,
        y: y,
        scale: scale,
        phase: phase,
        shadow: shadow,
        front: front,
        emissive: emissive,
        walk: walk,
        enterFrom: from,
        t0: t0,
        rotation: rotation,
        flip: flip,
      );
}

/// Una cuerda entre dos puntos de la escena (la que une al héroe y a su ayudante), con una curva floja.
class Rope {
  const Rope(this.a, this.b, {this.sag = 16, this.wrapA = 0, this.wrapB = 0});

  final Offset a;
  final Offset b;

  /// Cuánto cuelga por el medio (en unidades de la escena).
  final double sag;

  /// Medio ancho de la vuelta atada a la cintura en cada extremo (0 = el extremo queda suelto, p. ej. sale de cuadro).
  /// Sin esa vuelta la cuerda parece una línea que cruza la escena en lugar de algo atado a alguien.
  final double wrapA;
  final double wrapB;

  @override
  bool operator ==(Object other) =>
      other is Rope &&
      other.a == a &&
      other.b == b &&
      other.sag == sag &&
      other.wrapA == wrapA &&
      other.wrapB == wrapB;

  @override
  int get hashCode => Object.hash(a, b, sag, wrapA, wrapB);
}

/// Dibuja la escena, sus objetos y sus personajes. [clock] da los segundos transcurridos y repinta
/// en cada cambio.
class ScenePainter extends CustomPainter {
  ScenePainter({
    required this.scene,
    required this.actors,
    required this.clock,
    this.props = const [],
    this.tint,
    this.camera = false,
    this.vignette = false,
    this.ropes = const [],
    this.blurBackground = false,
    this.showBackground = true,
    this.view,
    this.still = const {},
    this.hide = const {},
  }) : super(repaint: clock);

  /// Partes animadas del fondo que se dibujan quietas (ids de nodo, p. ej. `wheel`, las aspas del molino).
  final Set<String> still;

  /// Partes animadas del fondo que no se dibujan (p. ej. `beam`, la luz del faro cuando está apagado).
  final Set<String> hide;

  /// `wheel` vale para `wheel`; `gull` vale para `gull4_`, `gull8_`… (las partes repetidas llevan número).
  static bool _matches(Set<String> ids, String id) =>
      ids.isNotEmpty && ids.any((p) => id == p || id.startsWith(p));

  final CompiledScene scene;
  final List<ActorInstance> actors;
  final List<ActorInstance> props;
  final ValueListenable<double> clock;
  final bool showBackground;

  /// Luz de la escena (noche, atardecer…): se multiplica sobre lo dibujado.
  final Color? tint;

  /// Desenfoca el fondo (los lugares y su luz se intuyen, pero el objeto manda): primer plano.
  final bool blurBackground;

  /// Cuerdas entre personajes (se dibujan por delante de ellos).
  final List<Rope> ropes;

  /// Oscurece los bordes para centrar la mirada en el objeto (primer plano).
  final bool vignette;

  /// Deriva suave de cámara (un empujón lento y un balanceo mínimo) para que la imagen no sea fija.
  final bool camera;

  /// Parte de la escena que se ve (coordenadas de la escena); `null` = toda.
  final Rect? view;

  /// Segundos que tarda un personaje en llegar caminando.
  static const double enterSeconds = 1.5;

  static final Paint _shadow = Paint()
    ..color = const Color(0x61000000); // negro al 38 %

  void _drawActor(Canvas canvas, ActorInstance a, double t) {
    var x = a.x;
    var clip = a.clip;
    var tt = t + a.phase;
    if (a.enterFrom != 0) {
      final p = ((t - a.t0) / enterSeconds).clamp(0.0, 1.0);
      if (p < 1) {
        x = a.x + a.enterFrom * (1 - Curves.easeOut.transform(p));
        clip = a.walk ?? clip;
        tt = t - a.t0;
      }
    }
    final pose = samplePose(a.rig.rig, clip, tt);
    if (a.shadow && a.rotation == 0 && !CompiledShape.outline) {
      final rx = 58 * a.scale * a.rig.rig.bodyScale + 8;
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(x, a.y + 4), width: rx * 2, height: 16),
          _shadow);
    }
    canvas.save();
    canvas.translate(x, a.y);
    if (a.rotation != 0) canvas.rotate(a.rotation * math.pi / 180);
    canvas.scale(a.flip ? -a.scale : a.scale, a.scale);
    a.rig.paint(canvas, pose);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = scene.scene;
    final v = view ?? Rect.fromLTWH(0, 0, s.width, s.height);
    final k = math.min(size.width / v.width, size.height / v.height);
    final t = clock.value;
    canvas.save();
    canvas.translate(
        (size.width - v.width * k) / 2, (size.height - v.height * k) / 2);
    canvas.scale(k);
    canvas.translate(-v.left, -v.top);
    canvas.clipRect(v);
    if (camera) {
      // z ≥ 1,03 y un balanceo < 1,5 % del ancho: nunca asoman los bordes.
      final z = 1.045 + 0.015 * math.sin(t * 0.35);
      canvas.translate(
          v.center.dx + math.sin(t * 0.21) * v.width * 0.011, v.center.dy);
      canvas.scale(z);
      canvas.translate(-v.center.dx, -v.center.dy);
    }

    if (showBackground) {
      if (blurBackground) {
        canvas.saveLayer(
          v.inflate(60),
          Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        );
      }
      for (final layer in scene.layers) {
        // Para colorear: el fondo se dibuja forma por forma (la imagen guardada ya tiene sus colores)
        if (CompiledShape.outline) {
          layer.node.draw(canvas, const {}, 0, 1);
        } else {
          canvas.drawPicture(layer.picture);
        }
        for (final c in layer.node.post) {
          final id = c.node.id;
          if (_matches(hide, id)) continue;
          c.draw(canvas, const {}, _matches(still, id) ? 0 : t, 1);
        }
      }
      if (blurBackground) canvas.restore();
    }
    for (final p in props) {
      if (!p.front && !p.emissive) _drawActor(canvas, p, t);
    }
    // De atrás hacia delante: el que pisa más abajo se dibuja encima.
    final ordered = [...actors]..sort((a, b) => a.y.compareTo(b.y));
    for (final a in ordered) {
      _drawActor(canvas, a, t);
    }
    for (final p in props) {
      if (p.front && !p.emissive) _drawActor(canvas, p, t);
    }
    for (final r in ropes) {
      final path = Path()
        ..moveTo(r.a.dx, r.a.dy)
        ..quadraticBezierTo((r.a.dx + r.b.dx) / 2,
            (r.a.dy + r.b.dy) / 2 + r.sag * 2, r.b.dx, r.b.dy);
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF3A2412));
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFFC9A06A));
      // La vuelta atada a la cintura (un aro y un nudo) en cada extremo que está en una persona
      for (final (end, wrap) in [(r.a, r.wrapA), (r.b, r.wrapB)]) {
        if (wrap <= 0) continue;
        final ring =
            Rect.fromCenter(center: end, width: wrap * 2, height: wrap * 0.8);
        canvas.drawOval(
            ring,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5
              ..color = const Color(0xFF3A2412));
        canvas.drawOval(
            ring,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.6
              ..color = const Color(0xFFC9A06A));
        canvas.drawCircle(end, 4.5, Paint()..color = const Color(0xFF3A2412));
        canvas.drawCircle(end, 2.6, Paint()..color = const Color(0xFFC9A06A));
      }
    }
    final light = CompiledShape.outline ? null : tint;
    if (light != null) {
      canvas.drawRect(
        v.inflate(40),
        Paint()
          ..color = light
          ..blendMode = BlendMode.modulate,
      );
    }
    for (final p in props) {
      if (p.emissive) _drawActor(canvas, p, t);
    }
    if (vignette && !CompiledShape.outline) {
      final r = v.longestSide * 0.62;
      canvas.drawRect(
        v.inflate(40),
        Paint()
          ..shader = ui.Gradient.radial(
            v.center,
            r,
            const [Color(0x00000000), Color(0x8C000000)],
            const [0.55, 1.0],
          ),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(ScenePainter old) =>
      old.scene != scene ||
      old.showBackground != showBackground ||
      old.view != view ||
      old.tint != tint ||
      old.camera != camera ||
      old.vignette != vignette ||
      old.blurBackground != blurBackground ||
      !listEquals(old.ropes, ropes) ||
      !listEquals(old.actors, actors) ||
      !listEquals(old.props, props) ||
      !setEquals(old.still, still) ||
      !setEquals(old.hide, hide);
}
