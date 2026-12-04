import 'package:caldero_engine/caldero_engine.dart';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:caldero_rig/caldero_rig.dart';
import 'package:flutter/material.dart' hide Clip;

import '../pack_loader.dart';
import 'art_library.dart';
import 'rig_renderer.dart';
import 'scene_painter.dart';

/// Animación de cada rol según el ánimo (`mood`) de la escena cuando la escena no dice otra cosa.
/// Los nombres son clips de `art/clips/humanoid.json`; lo desconocido cae en `calm`.
/// `extra` = los secundarios (Tomás, Lía, los vecinos…).
const Map<String, Map<String, String>> moodClips = {
  'calm': {
    'hero': 'idle',
    'helper': 'idle',
    'villain': 'idle',
    'extra': 'idle'
  },
  'tension': {
    'hero': 'surprised',
    'helper': 'surprised',
    'villain': 'talk',
    'extra': 'surprised'
  },
  'hope': {
    'hero': 'talk',
    'helper': 'talk',
    'villain': 'idle',
    'extra': 'idle'
  },
  'mystery': {
    'hero': 'surprised',
    'helper': 'idle',
    'villain': 'idle',
    'extra': 'idle'
  },
  'triumph': {
    'hero': 'cheer',
    'helper': 'cheer',
    'villain': 'scared',
    'extra': 'clap'
  },
  'sad': {'hero': 'sad', 'helper': 'think', 'villain': 'idle', 'extra': 'sad'},
  'joy': {'hero': 'cheer', 'helper': 'wave', 'villain': 'bow', 'extra': 'clap'},
  'sleep': {
    'hero': 'sleep',
    'helper': 'sleep',
    'villain': 'idle',
    'extra': 'sleep'
  },
};

/// Luz de cada ambiente: se multiplica sobre la escena.
const Map<String, Color> lightTints = {
  'dusk': Color(0xFFFFD2B0),
  'night': Color(0xFF8A90CC),
  'dark': Color(0xFF50567F),
  'cold': Color(0xFFD0E2FF),
};

/// Orden de aparición de izquierda a derecha en las escenas antiguas (`actors`).
const List<String> roleOrder = ['hero', 'helper', 'villain'];

/// Los dibujos de personajes y objetos, compilados SOLO cuando se piden (hay variantes de cada personaje
/// —con miedo, en pijama— y la mayoría de los cuentos no las usa).
class LazyRigs extends MapBase<String, CompiledRig> {
  LazyRigs(this._source);

  final Map<String, Rig> _source;
  final Map<String, CompiledRig> _compiled = {};

  @override
  CompiledRig? operator [](Object? key) {
    final rig = _source[key];
    return rig == null
        ? null
        : _compiled.putIfAbsent(key! as String, () => CompiledRig(rig));
  }

  @override
  void operator []=(String key, CompiledRig value) =>
      throw UnsupportedError('solo lectura');

  @override
  void clear() => throw UnsupportedError('solo lectura');

  @override
  Iterable<String> get keys => _source.keys;

  @override
  CompiledRig? remove(Object? key) => throw UnsupportedError('solo lectura');

  @override
  bool containsKey(Object? key) => _source.containsKey(key);
}

/// Gestos que se dibujan con la cara de miedo (ceño preocupado, boca hacia abajo) si el personaje tiene esa
/// variante (`<id>_miedo`), y con pijama (`<id>_pijama`, sin armadura ni armas) si duerme.
const Set<String> fearClips = {
  'shiver',
  'scared',
  'hide',
  'sad',
  'sit_sad',
  'sneak',
  'freeze',
  // La risita tapándose la boca: sin espada ni escudo (la variante sin armas; la cara la pone la animación)
  'giggle',
};

/// Arte listo para dibujar: personajes compilados y escenas compiladas bajo demanda.
class StageArt {
  StageArt(this.library) : rigs = LazyRigs(library.rigs);

  final ArtLibrary library;
  final Map<String, CompiledRig> rigs;
  final Map<String, CompiledScene> _scenes = {};

  /// Escena compilada del lugar [placeId] a la hora [time] y en la estación [season] (ver
  /// [PlaceArt.looks]), o `null` si ese lugar no tiene arte.
  CompiledScene? sceneFor(String placeId, {String? time, String? season}) {
    final place = library.places[placeId];
    final scene = place == null
        ? null
        : library.scenes[place.sceneId(time: time, season: season)];
    if (scene == null) return null;
    return _scenes.putIfAbsent(scene.id, () => CompiledScene(scene));
  }

  /// Un clip por nombre, de los personajes o de los objetos.
  Clip? clip(String? name) =>
      library.clips.clips[name] ?? library.propClips[name];
}

/// Lo que se ve en una escena del cuento.
class StageSetup {
  const StageSetup({
    required this.placeId,
    required this.place,
    required this.scene,
    required this.actors,
    required this.view,
    this.props = const [],
    this.tint,
    this.focus = false,
    this.ropes = const [],
    this.still = const {},
    this.hide = const {},
  });

  final String placeId;
  final PlaceArt place;
  final CompiledScene scene;
  final List<ActorInstance> actors;

  /// Parte de la escena que se ve: la ventana del lugar o, en un primer plano, el recuadro sobre el objeto.
  final Rect view;

  /// Primer plano de un objeto (sin personajes, con viñeta): para que se vea lo que el texto cuenta.
  final bool focus;

  /// Cuerdas entre personajes (la que el ayudante ata a la cintura del héroe).
  final List<Rope> ropes;

  /// Partes animadas del fondo que se quedan quietas porque el texto lo dice (`still`: las aspas `wheel` cuando
  /// «no hay viento y el molino no gira»).
  final Set<String> still;

  /// Partes animadas del fondo que no se ven porque el texto lo dice (`hide`: la luz del faro `beam` cuando «la
  /// lámpara se apagó»).
  final Set<String> hide;

  /// Objetos de la trama (campana, olla, linterna…).
  final List<ActorInstance> props;

  /// Luz de la escena, o `null` (pleno día).
  final Color? tint;
}

/// Decide fondo, personajes, objetos, animación y luz de una escena del cuento a partir de sus
/// directivas y del reparto. Devuelve `null` si no hay arte para ese lugar.
///
/// Directivas: `bg` (ranura de lugar), `time` (`dia`, `amanecer`, `atardecer`, `noche`) y `season`
/// (`invierno`, `primavera`, `otono`) que eligen la luz del fondo, `stage` (lista de personajes de izquierda a
/// derecha: `who` = ranura del reparto o `rig` = secundario, con `clip` y `x` opcionales; en packs antiguos,
/// `actors`), `mood`, `props` (`prop`, `x`, `clip`, `scale`, `lift`, `front`, `emit`), `focus` (primer plano de
/// un objeto: `prop`, `x`, `lift`, `clip`, `scale`, `fill`), `light`, `still` (partes del fondo que no se mueven,
/// p. ej. `["wheel"]`: el molino quieto cuando el cuento dice que no hay viento) y `hide` (partes del fondo que no se
/// ven, p. ej. `["beam"]`: la luz del faro cuando se apagó).
StageSetup? stageFor(
  StageArt art,
  Map<String, Entity> cast,
  Map<String, Object?> directives,
) {
  // `bg` es la ranura de lugar del reparto (premisas: `torre`, `bosque`…; esquema 1: `place`/`place2`).
  final bg = directives['bg'];
  final slot = bg is String ? cast[bg] : null;
  final placeEntity = slot is Place ? slot : cast['place'];
  if (placeEntity == null) return null;
  final place = art.library.places[placeEntity.id];
  final time = directives['time'];
  final season = directives['season'];
  final scene = art.sceneFor(
    placeEntity.id,
    time: time is String ? time : null,
    season: season is String ? season : null,
  );
  if (place == null || scene == null) return null;
  final focus = directives['focus'];
  if (focus is Map) {
    final f = _focusSetup(art, placeEntity.id, place, scene, focus, directives);
    if (f != null) return f;
  }

  var entries = stageEntries(directives);
  if (directives['stage'] == null && directives['actors'] == null) {
    entries = const [StageEntry(who: 'hero')];
  }
  final mood = directives['mood'];
  final clips = moodClips[mood] ?? moodClips['calm']!;
  final view = place.view;

  // Los personajes con rig se reparten a partes iguales; `x` fija la posición de uno concreto.
  final resolved = <(String rigId, StageEntry e, String role)>[];
  for (final e in entries) {
    final who = e.who;
    final rigId = who != null ? cast[who]?.id : e.rig;
    if (rigId == null || !art.rigs.containsKey(rigId)) continue;
    resolved.add((rigId, e, who ?? 'extra'));
  }
  final n = resolved.length;
  final actors = <ActorInstance>[];
  // Quien tiene un objeto del cuento a su lado (`near`) lo sostiene o lo toca: sale con las manos libres (sin
  // espada, escudo, arco ni catalejo), si su dibujo tiene esa variante.
  final handsBusy = <String>{
    for (final p in (directives['props'] is List
        ? directives['props']! as List
        : const []))
      if (p is Map && p['near'] != null) '${p['near']}',
  };
  final byKey = <String, ActorInstance>{};
  final sitting = <ActorInstance>[];
  for (var i = 0; i < n; i++) {
    final (rigId, e, role) = resolved[i];
    final clipName = e.clip ?? clips[role == 'extra' ? 'extra' : role];
    final clip = art.clip(e.clip) ?? art.clip(clipName) ?? art.clip('idle');
    if (clip == null) continue;
    // Cara de miedo o pijama según lo que hace (si el personaje tiene esa variante)
    // Tumbado en la cama (dormido o no) se ve en pijama, sin casco ni armadura
    // De noche en un cuarto con cama, el protagonista va en pijama toda la escena (también de pie): no se viste de
    // caballero para levantarse a mirar una sombra.
    final bedtime = time == 'noche' &&
        placeEntity is Place &&
        (placeEntity.features?.contains('cama') ?? false) &&
        role == 'hero';
    final variant = clipName == 'sleep' || (e.rotate ?? 0) != 0 || bedtime
        ? 'pijama'
        : fearClips.contains(clipName)
            ? 'miedo'
            : (handsBusy.contains(e.who ?? e.rig ?? rigId) ? 'manos' : null);
    final dressed = variant != null && art.rigs.containsKey('${rigId}_$variant')
        ? '${rigId}_$variant'
        : rigId;
    // Con 4 o más personajes, los impares se adelantan y empequeñecen un poco para dar profundidad;
    // con pocos, crecen un poco para llenar la imagen.
    final back = n >= 4 && i.isOdd;
    final framing = n <= 2 ? 1.2 : (n == 3 ? 1.1 : 1.0);
    final actor = ActorInstance(
      rig: art.rigs[dressed]!,
      clip: clip,
      x: view.left + view.width * (e.x ?? (0.08 + 0.84 * (i + 0.5) / n)),
      y: place.floor - (back ? 8 : 0) - (e.lift ?? 0),
      scale: place.scale *
          framing *
          (art.library.sizes[rigId] ?? 1) *
          (back ? 0.95 : 1) *
          (e.scale ?? 1),
      phase: i * 0.7,
      rotation: e.rotate ?? 0,
    );
    actors.add(actor);
    byKey[e.who ?? e.rig ?? rigId] = actor;
    if (sitClips.contains(clipName) && (e.lift ?? 0) == 0) {
      sitting.add(actor);
    }
  }

  final props = <ActorInstance>[...seatsFor(art, place, sitting, directives)];
  final rawProps = directives['props'];
  if (rawProps is List) {
    for (final p in rawProps) {
      if (p is! Map) continue;
      final rig = art.rigs[p['prop']];
      final clip = art.clip(p['clip'] as String?) ?? art.clip('still');
      if (rig == null || clip == null) continue;
      // `near`: junto a un personaje (en su mano, a sus pies); `dx` = fracción del ancho visible a su derecha
      final near = p['near'] == null ? null : byKey[p['near']];
      final x = near != null
          ? near.x + view.width * ((p['dx'] as num?)?.toDouble() ?? 0)
          : view.left + view.width * ((p['x'] as num?)?.toDouble() ?? 0.5);
      final lift = (p['lift'] as num?)?.toDouble();
      props.add(ActorInstance(
        rig: rig,
        clip: clip,
        x: x,
        y: (near?.y ?? place.floor) - (lift ?? 0),
        scale: place.scale * ((p['scale'] as num?)?.toDouble() ?? 1),
        shadow: lift == null,
        front: p['front'] == true || near != null && p['front'] != false,
        emissive: p['emit'] == true,
      ));
    }
  }

  // Cuerdas entre personajes: `rope: {from, to, sag}` (o una lista); `to` puede ser `left`/`right` (sale de cuadro)
  final ropes = <Rope>[];
  final rawRope = directives['rope'];
  for (final r in rawRope is List ? rawRope : [if (rawRope != null) rawRope]) {
    if (r is! Map) continue;
    final from = byKey[r['from']];
    if (from == null) continue;
    final to = byKey[r['to']];
    Offset waist(ActorInstance a) => Offset(a.x, a.y - 78 * a.scale);
    final a = waist(from);
    final b = to != null
        ? waist(to)
        : Offset(
            r['to'] == 'left' ? view.left - 20 : view.right + 20, a.dy + 4);
    ropes.add(Rope(
      a,
      b,
      sag: (r['sag'] as num?)?.toDouble() ?? 16,
      wrapA: 17 * from.scale,
      wrapB: to == null ? 0 : 17 * to.scale,
    ));
  }

  final faced = faceEachOther(actors, props, view);
  return StageSetup(
    placeId: placeEntity.id,
    place: place,
    scene: scene,
    actors: faced.$1,
    view: view,
    props: faced.$2,
    tint: lightTints[directives['light']],
    ropes: ropes,
    still: sceneParts(directives, 'still'),
    hide: sceneParts(directives, 'hide'),
  );
}

/// Gestos sentados: quien los hace necesita algo debajo (ver [seatsFor]).
const Set<String> sitClips = {'sit', 'sit_sad'};

/// Un asiento del lugar (banco en la aldea, tronco en la colina, cajón en el barco…) detrás de cada personaje sentado,
/// a su misma escala, para que nadie se siente en el aire. No se pone a quien está subido a algo (`lift`: las piedras
/// del río, los escalones), ni si la escena dice `"seat": false` (se sienta en algo que ya está dibujado).
List<ActorInstance> seatsFor(StageArt art, PlaceArt place,
    List<ActorInstance> sitting, Map<String, Object?> directives) {
  final seat = place.seat == null ? null : art.rigs[place.seat];
  final still = art.clip('still');
  if (seat == null || still == null || directives['seat'] == false) {
    return const [];
  }
  return [
    for (final a in sitting)
      ActorInstance(rig: seat, clip: still, x: a.x, y: a.y, scale: a.scale),
  ];
}

/// Partes del fondo que la escena pide quietas (`still`) u ocultas (`hide`).
Set<String> sceneParts(Map<String, Object?> directives, String key) {
  final raw = directives[key];
  return {
    if (raw is List)
      for (final e in raw)
        if (e is String) e,
  };
}

/// Los dibujos de perfil (la tortuga, la cabrita, el loro…) miran hacia el personaje más cercano, o hacia el centro
/// de la escena si están solos: nadie le da la espalda a quien le habla. Los dibujados de frente no cambian.
(List<ActorInstance>, List<ActorInstance>) faceEachOther(
    List<ActorInstance> actors, List<ActorInstance> props, Rect view) {
  ActorInstance face(ActorInstance a) {
    final native = a.rig.facing;
    if (native == 0) return a;
    ActorInstance? nearest;
    for (final o in actors) {
      if (identical(o, a) || (o.x - a.x).abs() < 1) continue;
      if (nearest == null || (o.x - a.x).abs() < (nearest.x - a.x).abs()) {
        nearest = o;
      }
    }
    final targetX = nearest?.x ?? view.center.dx;
    final dir = (targetX - a.x).sign.toInt();
    if (dir == 0) return a;
    return a.flipped(dir != native);
  }

  return ([for (final a in actors) face(a)], [for (final p in props) face(p)]);
}

/// Primer plano: un objeto grande en el centro, sin personajes. El recuadro se calcula con el tamaño del
/// dibujo del objeto para que ocupe `fill` (por defecto la mitad) del encuadre, sin salirse de la escena.
StageSetup? _focusSetup(
  StageArt art,
  String placeId,
  PlaceArt place,
  CompiledScene scene,
  Map<Object?, Object?> focus,
  Map<String, Object?> directives,
) {
  final rig = art.rigs[focus['prop']];
  final clip = art.clip(focus['clip'] as String?) ?? art.clip('still');
  if (rig == null || clip == null) return null;
  final base = place.view;
  final sc = place.scale * ((focus['scale'] as num?)?.toDouble() ?? 1);
  final lift = (focus['lift'] as num?)?.toDouble() ?? 0;
  final px = base.left + base.width * ((focus['x'] as num?)?.toDouble() ?? 0.5);
  final py = place.floor - lift;
  final vb = rig.rig.viewBox;
  final fill = (focus['fill'] as num?)?.toDouble() ?? 0.5;
  final ratio = base.width / base.height;
  var vh = vb[3] * sc / fill;
  var vw = vh * ratio;
  if (vb[2] * sc > vw * fill * 1.5) {
    vw = vb[2] * sc / (fill * 1.5);
    vh = vw / ratio;
  }
  final sw = scene.scene.width.toDouble();
  final sh = scene.scene.height.toDouble();
  vw = vw.clamp(40.0, base.width);
  vh = vw / ratio;
  final cx = px + (vb[0] + vb[2] / 2) * sc;
  final cy = py + (vb[1] + vb[3] / 2) * sc;
  final left = (cx - vw / 2).clamp(base.left, base.right - vw);
  final top = (cy - vh / 2).clamp(base.top, base.bottom - vh);
  assert(left + vw <= sw + 0.01 && top + vh <= sh + 0.01);
  final item = ActorInstance(
    rig: rig,
    clip: clip,
    x: px,
    y: py,
    scale: sc,
    shadow: lift == 0,
  );
  final extra = <ActorInstance>[];
  final rawProps = directives['props'];
  if (rawProps is List) {
    for (final p in rawProps) {
      if (p is! Map || p['prop'] == focus['prop']) continue;
      final r = art.rigs[p['prop']];
      final c = art.clip(p['clip'] as String?) ?? art.clip('still');
      if (r == null || c == null) continue;
      extra.add(ActorInstance(
        rig: r,
        clip: c,
        x: base.left + base.width * ((p['x'] as num?)?.toDouble() ?? 0.5),
        y: place.floor - ((p['lift'] as num?)?.toDouble() ?? 0),
        scale: place.scale * ((p['scale'] as num?)?.toDouble() ?? 1),
        shadow: (p['lift'] as num?) == null,
        emissive: p['emit'] == true,
      ));
    }
  }
  return StageSetup(
    placeId: placeId,
    place: place,
    scene: scene,
    actors: const [],
    view: Rect.fromLTWH(left, top, vw, vh),
    props: [item, ...extra],
    tint: lightTints[directives['light']],
    focus: true,
    still: sceneParts(directives, 'still'),
    hide: sceneParts(directives, 'hide'),
  );
}

/// Los personajes de [setup] llegan caminando al aparecer la escena (desde el lado en que están).
List<ActorInstance> withEntrance(StageSetup setup, StageArt? art, double t0) {
  final walk = art?.clip('walk');
  final center = setup.view.center.dx;
  final dist = setup.view.width * 0.3;
  return [
    for (final a in setup.actors)
      // Quien está tumbado (dormido) no llega caminando: ya está en la cama
      if (a.rotation != 0)
        a
      else
        a.entering(t0: t0, walk: walk, from: a.x < center ? -dist : dist),
  ];
}

/// Carga el arte del pack [pack]; si falta o está roto devuelve `null` (el cuento se lee igual, sin dibujos).
Future<StageArt?> loadStageArt(AssetBundle bundle,
    {String pack = defaultPackId}) async {
  try {
    return StageArt(await loadArtLibrary(bundle, pack: pack));
  } catch (e) {
    debugPrint('Sin arte para los cuentos: $e');
    return null;
  }
}

/// Ventana animada con el fondo del lugar, los personajes y los objetos de una escena del cuento.
/// Al aparecer en pantalla los personajes llegan caminando; la cámara se mueve apenas.
class StoryStage extends StatefulWidget {
  const StoryStage({
    super.key,
    required this.setup,
    required this.clock,
    this.art,
    this.animate = true,
  });

  final StageSetup setup;
  final ValueListenable<double> clock;

  /// Para el clip de caminar; si falta, no hay entrada.
  final StageArt? art;

  /// Si es `false`, todo se queda quieto (pruebas, «reducir movimiento»).
  final bool animate;

  @override
  State<StoryStage> createState() => _StoryStageState();
}

class _StoryStageState extends State<StoryStage> {
  late List<ActorInstance> _actors = _build();

  List<ActorInstance> _build() => widget.animate
      ? withEntrance(widget.setup, widget.art, widget.clock.value)
      : widget.setup.actors;

  @override
  void didUpdateWidget(StoryStage old) {
    super.didUpdateWidget(old);
    if (old.setup != widget.setup || old.animate != widget.animate) {
      _actors = _build();
    }
  }

  @override
  Widget build(BuildContext context) {
    final setup = widget.setup;
    final Rect view = setup.view;
    return Semantics(
      label: 'Ilustración animada del cuento',
      image: true,
      child: Center(
        // En pantallas anchas (tableta, horizontal) el dibujo no crece sin límite.
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(
              aspectRatio: view.width / view.height,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: ScenePainter(
                    scene: setup.scene,
                    actors: _actors,
                    props: setup.props,
                    tint: setup.tint,
                    camera: widget.animate && !setup.focus,
                    vignette: setup.focus,
                    ropes: setup.ropes,
                    still: setup.still,
                    hide: setup.hide,
                    blurBackground: setup.focus,
                    clock: widget.clock,
                    view: view,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
