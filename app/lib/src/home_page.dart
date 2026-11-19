import 'dart:async';

import 'package:caldero_engine/caldero_engine.dart';
import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/material.dart';

import 'art/coloring_page.dart';
import 'art/story_stage.dart';
import 'catalog/catalog_widgets.dart';
import 'catalog/explore_tab.dart';
import 'catalog/story_catalog.dart';
import 'catalog/story_detail_page.dart';
import 'feedback/feedback_service.dart';
import 'feedback/feedback_store.dart';
import 'feedback/rating_card.dart';
import 'guide/holograma_guide.dart';
import 'widget/tonight_widget.dart';
import 'home/news.dart';
import 'narration/recorded_voice.dart';
import 'recordings/family_recordings.dart';
import 'recordings/recorder_page.dart';
import 'progress/progress_tab.dart';
import 'progress/reading_progress.dart';
import 'pack_loader.dart';
import 'packs/pack_catalog.dart';
import 'packs/packs_tab.dart';
import 'seed.dart';
import 'settings/app_settings.dart';
import 'settings_page.dart';
import 'share.dart';
import 'shelf/my_stories_tab.dart';
import 'store/access.dart';
import 'store/my_plan_page.dart';
import 'store/paywall_page.dart';
import 'shelf/story_shelf.dart';
import 'story_page.dart';
import 'story_queue_page.dart';
import 'ui/children_page.dart';
import 'ui/hero_banner.dart';
import 'ui/hero_gender_dialog.dart';
import 'ui/moral_style.dart';
import 'home/moral_shelves.dart';
import 'ui/night_background.dart';
import 'ui/palette.dart';
import 'brand.dart';
import 'brand.dart' as brand show catalogOnly;

/// Pantalla de inicio, pensada para que la entienda un niño: una portada viva, tarjetas grandes para elegir lo
/// que se aprende y un único botón enorme para crear el cuento. Tres pestañas: Inicio, Explorar y Mis cuentos.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.bundle,
    required this.seedProvider,
    required this.feedback,
    required this.shelf,
    this.progress,
    this.animateArt = true,
    this.catalogOnly = brand.catalogOnly,
    this.coloringSender = shareColoringPage,
    this.tonightWidget,
  });

  /// Lanzamiento (`brand.catalogOnly`): solo los cuentos del catálogo grabado, contados siempre igual.
  final bool catalogOnly;

  /// Cómo se entrega el dibujo para colorear (por defecto, el menú de compartir; las pruebas ponen uno de mentira).
  final ColoringSender coloringSender;

  /// El widget de la pantalla de inicio (nada en las pruebas).
  final TonightWidget? tonightWidget;

  /// Progreso y premios (por defecto, en memoria).
  final ReadingProgress? progress;

  final bool animateArt;
  final AssetBundle bundle;
  final SeedProvider seedProvider;
  final FeedbackService feedback;
  final StoryShelf shelf;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  /// Packs y dibujos ya leídos, por id de paquete: cada uno se carga una vez y se comparte con todos sus cuentos.
  final Map<String, Future<Pack>> _packs = {};
  final Map<String, Future<StageArt?>> _arts = {};

  Future<Pack> _packFor(String id) =>
      _packs[id] ??= loadPack(widget.bundle, path: packPath(id));

  Future<StageArt?> _artFor(String id) =>
      _arts[id] ??= loadStageArt(widget.bundle, pack: id);

  late final ReadingProgress _progress =
      widget.progress ?? ReadingProgress(MemoryShelfStore());

  /// Dibujos animados: los de la app (las pruebas los paran) y el ajuste de la familia.
  bool get _animate =>
      widget.animateArt &&
      (SettingsScope.maybeOf(context)?.animatedArt ?? true);

  /// Catálogo de los paquetes abiertos (se arma una vez) y vistas previas del niño activo.
  Future<StoryCatalog>? _catalog;
  CatalogPreviews? _previews;

  /// El catálogo ya armado (para elegir «otro cuento» del catálogo fijo sin esperar).
  StoryCatalog? _catalogReady;

  Future<StoryCatalog> _catalogFuture() => _catalog ??= () async {
        // Lanzamiento: solo los cuentos grabados. Si el catálogo fijo no se pudo leer, se usan todos.
        final fixed =
            widget.catalogOnly ? await loadFixedCatalog(widget.bundle) : null;
        final ids = [
          for (final i in packCatalog)
            if (i.available) i.id
        ];
        final packs = <String, Pack>{};
        for (final id in ids) {
          try {
            packs[id] = await _packFor(id);
          } catch (_) {
            // un paquete que no carga no tumba el catálogo
          }
        }
        return _catalogReady = StoryCatalog.fromPacks(
          packs,
          fixed: fixed == null || fixed.isEmpty ? null : fixed,
        );
      }();

  CatalogPreviews _previewsFor(AppSettings? settings) {
    final c = settings?.child;
    final p = _previews;
    if (p != null && p.sameChild(c?.age, c?.heroName, c?.heroGender)) {
      return p;
    }
    return _previews = CatalogPreviews(
        childAge: c?.age, heroName: c?.heroName, heroGender: c?.heroGender);
  }

  /// La ficha de un cuento del catálogo; desde ella se abre en el modo elegido.
  void _openCatalogStory(CatalogStory s) {
    final access = AccessScope.read(context);
    final settings = SettingsScope.maybeOf(context);
    final previews = _previewsFor(settings);
    final preview = previews.of(s);
    final opts = s.options(
      childAge: settings?.child.age,
      heroName: settings?.child.heroName,
      heroGender: settings?.child.heroGender,
    );
    final recordings = FamilyRecordingsScope.maybeOf(context);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (detail) => ListenableBuilder(
        listenable:
            Listenable.merge([access, if (recordings != null) recordings]),
        builder: (detail, _) {
          final readable = access.canRead(s.pack.id, s.premise.id);
          final familyVoice = preview == null || recordings == null
              ? null
              : recordings.voiceFor(s.key, recordingTexts(preview));
          return StoryDetailPage(
            familyVoice:
                familyVoice == null ? null : recordings!.of(s.key)?.voice,
            onListenFamily: familyVoice == null
                ? null
                : () => _tellCatalog(s, opts,
                    start: StoryStart.watch, voice: familyVoice),
            onColoring: !readable || preview == null
                ? null
                : () => _coloring(s, preview),
            onRecord: !readable || preview == null || recordings == null
                ? null
                : () => Navigator.of(detail).push(MaterialPageRoute<bool>(
                      builder: (_) => RecorderPage(
                        story: preview,
                        storyKey: s.key,
                        recordings: recordings,
                      ),
                    )),
            locked: !access.canRead(s.pack.id, s.premise.id),
            rating: access.ratingOf(s.pack.id, s.premise.id),
            onUnlock: () => openPaywall(detail,
                reason: '«${s.title}» es de la suscripción.'),
            story: s,
            preview: preview,
            artFor: _artFor,
            shelf: widget.shelf,
            entry: preview == null
                ? null
                : ShelfEntry.fromStory(
                    preview,
                    option: opts.valueId,
                    premiseId: s.premise.id,
                    age: opts.age,
                    heroName: opts.heroName,
                    heroGender: opts.heroGender,
                    childId: settings?.child.id,
                  ),
            onStart: (start) => _tellCatalog(s, opts, start: start),
          );
        },
      ),
    ));
  }

  /// La enseñanza del último cuento que se pidió por enseñanza («Contar uno» de una fila): «Contar otro cuento»
  /// sigue con ella. `null` = cualquiera.
  String? _selectedMoral;

  /// El desplazamiento del inicio (vuelve arriba al terminar un cuento).
  final _homeScroll = ScrollController();

  /// El último cuento que contaron los botones (para no repetirlo seguido).
  String? _lastToldRef;

  /// Los cuentos que esta familia puede leer ahora (todos con la suscripción; sin ella, los gratis y el regalo),
  /// ya con el nombre del niño. `null` si el catálogo aún carga.
  Future<List<CatalogStory>> _readable() async {
    final access = AccessScope.read(context);
    final child = SettingsScope.maybeOf(context)?.child;
    final catalog = (await _catalogFuture())
        .withAccess(hidden: access.hiddenStories)
        .forChild(heroName: child?.heroName, heroGender: child?.heroGender);
    return [
      for (final s in catalog.stories)
        if (access.canRead(s.pack.id, s.premise.id)) s,
    ];
  }

  void _tellPicked(CatalogStory s) {
    final child = SettingsScope.maybeOf(context)?.child;
    _lastToldRef = s.key;
    _tellCatalog(
      s,
      s.options(
        childAge: child?.age,
        heroName: child?.heroName,
        heroGender: child?.heroGender,
      ),
    );
  }

  /// Uno al azar de [pool], nunca el mismo dos veces seguidas si hay otro.
  CatalogStory _pick(List<CatalogStory> pool) {
    final fresh = [
      for (final s in pool)
        if (s.key != _lastToldRef) s,
    ];
    final from = fresh.isNotEmpty ? fresh : pool;
    return from[widget.seedProvider().abs() % from.length];
  }

  /// «Contar uno» de una enseñanza: siempre de esa enseñanza (nunca cambia sin avisar). Con la suscripción y el
  /// caldero, crea uno nuevo; con el catálogo fijo, uno de los que pueden leer, del paquete abierto si hay. Si no
  /// pueden leer ninguno de esa enseñanza, lo dice y ofrece la suscripción.
  Future<void> _tellMoral(Pack pack, String moralId, String moralName) async {
    _selectedMoral = moralId;
    final access = AccessScope.read(context);
    if (access.premium && !widget.catalogOnly) {
      return _openStory(pack, seed: null, option: moralId);
    }
    final readable = await _readable();
    if (!mounted) return;
    final byMoral = [
      for (final s in readable)
        if (s.moral?.id == moralId) s,
    ];
    if (byMoral.isEmpty) {
      await openPaywall(context,
          reason: 'Los cuentos de $moralName son de la suscripción. '
              'Puedes leer gratis la primera página de cada uno.');
      return;
    }
    final inPack = [
      for (final s in byMoral)
        if (s.pack.id == pack.id) s,
    ];
    _tellPicked(_pick(inPack.length > 1 ? inPack : byMoral));
  }

  /// «Contar un cuento»: el de «Para esta noche» (lo que se ve es lo que se cuenta). Con la suscripción y el
  /// caldero, crea uno nuevo.
  Future<void> _create(Pack pack) async {
    _selectedMoral = null;
    final access = AccessScope.read(context);
    if (access.premium && !widget.catalogOnly) {
      return _openStory(pack, seed: null, option: null);
    }
    final readable = await _readable();
    if (!mounted) return;
    if (readable.isEmpty) {
      await openPaywall(context);
      return;
    }
    final tonight = _tonight(readable);
    final s = tonight.isNotEmpty && tonight.first.key != _lastToldRef
        ? tonight.first
        : _pick(readable);
    _tellPicked(s);
  }

  /// «Sorpréndeme»: uno al azar de los que pueden leer.
  Future<void> _surprise() async {
    _selectedMoral = null;
    final readable = await _readable();
    if (!mounted) return;
    if (readable.isEmpty) {
      await openPaywall(context);
      return;
    }
    _tellPicked(_pick(readable));
  }

  /// Los recomendados de hoy para el niño activo (el primero es «el cuento de esta noche»).
  List<CatalogStory> _tonight(List<CatalogStory> readable) {
    final child = SettingsScope.maybeOf(context)?.child;
    return recommend(
      StoryCatalog(readable),
      childAge: child?.age,
      childId: child?.id,
      day: DateTime.now().toIso8601String().substring(0, 10),
      recent: [
        for (final e in widget.shelf.recent)
          (premiseId: e.premiseId, packId: e.packId, moralId: e.moralId),
      ],
    );
  }

  /// Un dibujo para colorear del cuento: la escena con más personajes (o la primera), en líneas negras, para
  /// imprimir desde el menú de compartir.
  Future<void> _coloring(CatalogStory s, Story story) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final art = await _artFor(s.pack.id);
    if (art == null) {
      messenger?.showSnackBar(
          const SnackBar(content: Text('Este cuento no tiene dibujos ahora.')));
      return;
    }
    StageSetup? best;
    for (final sc in story.scenes) {
      if (sc.directives['focus'] is Map) continue;
      final setup = stageFor(art, story.cast, sc.directives);
      if (setup != null &&
          (best == null || setup.actors.length > best.actors.length)) {
        best = setup;
      }
    }
    if (best == null) return;
    final png = await coloringPagePng(best);
    await widget.coloringSender(png, s.title);
  }

  /// La radio de cuentos: en «Solo escuchar», uno detrás de otro al azar (de los que pueden leer), sin repetir el
  /// anterior, hasta que la apaguen.
  void _radio(StoryCatalog catalog) {
    final access = AccessScope.read(context);
    final previews = _previewsFor(SettingsScope.maybeOf(context));
    final pool = [
      for (final s in catalog.withAccess(hidden: access.hiddenStories).stories)
        if (access.canRead(s.pack.id, s.premise.id)) s,
    ];
    if (pool.isEmpty) return;
    final order = [...pool]..shuffle();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => StoryQueuePage(
        title: 'Radio de cuentos',
        storyAt: (i) => previews.of(order[i % order.length]),
      ),
    ));
  }

  /// Los favoritos seguidos, en «Solo escuchar» (los que se pueden leer y vienen del catálogo).
  Future<void> _playFavorites(List<ShelfEntry> entries) async {
    final access = AccessScope.read(context);
    final previews = _previewsFor(SettingsScope.maybeOf(context));
    final catalog = await _catalogFuture();
    if (!mounted) return;
    final stories = <Story>[
      for (final e in entries)
        if (e.premiseId != null && access.canRead(e.packId, e.premiseId!))
          if (catalog.stories
                  .where((s) => s.key == '${e.packId}:${e.premiseId}')
                  .firstOrNull
              case final s?)
            if (previews.of(s) case final st?) st,
    ];
    if (stories.isEmpty) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => StoryQueuePage(
        title: 'Mis favoritos',
        length: stories.length,
        storyAt: (i) => i < stories.length ? stories[i] : null,
      ),
    ));
  }

  /// Cuenta un cuento del catálogo con sus opciones (las fijas si es del catálogo grabado).
  void _tellCatalog(
    CatalogStory s,
    StoryOptions opts, {
    StoryStart start = StoryStart.reader,
    RecordedVoice? voice,
  }) =>
      _tell(
        s.pack,
        seed: s.seed,
        option: opts.valueId,
        premiseId: s.premise.id,
        start: start,
        catalog: opts,
        fixed: s.fixed,
        voice: voice,
      );

  /// «Contar otro cuento» con el catálogo fijo: otro del mismo paquete (el reproductor ya tiene sus dibujos), de la
  /// enseñanza elegida si hay alguno. `null` si no hay otro.
  CatalogStory? _anotherFixed(Pack pack, String? current) {
    final access = AccessScope.read(context);
    final stories = [
      for (final s in _catalogReady?.stories ?? const <CatalogStory>[])
        if (s.fixed &&
            s.pack.id == pack.id &&
            s.premise.id != current &&
            !access.hiddenStories.contains(s.key) &&
            access.canRead(s.pack.id, s.premise.id))
          s,
    ];
    if (stories.isEmpty) return null;
    final byMoral = [
      for (final s in stories)
        if (s.moral?.id == _selectedMoral) s,
    ];
    final pool =
        _selectedMoral != null && byMoral.isNotEmpty ? byMoral : stories;
    return pool[widget.seedProvider().abs() % pool.length];
  }

  /// La corona de arriba: sin la suscripción, los planes; con ella, «Mi plan».
  void _openPlan() {
    if (AccessScope.read(context).premium) {
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const MyPlanPage()));
    } else {
      openPaywall(context);
    }
  }

  /// Los paquetes (los suyos y los que vienen); al abrir uno, vuelve al inicio con ese paquete.
  void _openPacks() {
    final settings = SettingsScope.maybeOf(context);
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (context) => Scaffold(
        backgroundColor: Palette.skyLow,
        appBar: AppBar(
            backgroundColor: Palette.skyTop, title: const Text('Paquetes')),
        body: PacksTab(
          onOpenPack: (p) {
            settings?.setPack(p.id);
            Navigator.of(context).pop();
            setState(() => _tab = 0);
          },
          coverFor: _coverFor,
          openId: settings?.packId ?? defaultPackId,
        ),
      ),
    ));
  }

  /// 0 = Inicio, 1 = Explorar, 2 = Mis cuentos, 3 = Premios.
  int _tab = 0;

  /// Cuento leído hasta el final que aún no valoraron (se pregunta con calma, no en plena noche).
  PendingStory? _pending;

  /// Ya respondieron la tarjeta pendiente: se deja a la vista con su «gracias» hasta el próximo cuento.
  bool _pendingAnswered = false;
  Future<String?>? _pendingRating;

  @override
  void initState() {
    super.initState();
    widget.shelf.load();
    _progress.load();
    widget.feedback.flush(); // envía lo que haya esperando; nunca bloquea
    widget.feedback.pendingChanges.addListener(_refreshPending);
    _refreshPending();
    final tw = widget.tonightWidget;
    if (tw != null) {
      widget.shelf.addListener(_syncWidget);
      _widgetTaps = tw.taps.listen(_openFromWidget);
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        _openFromWidget(await tw.launchedWith());
        _syncWidget();
      });
    }
  }

  StreamSubscription<String?>? _widgetTaps;

  /// Pone en el widget de la pantalla de inicio el cuento de esta noche (el mismo que «Contar un cuento»).
  Future<void> _syncWidget() async {
    final tw = widget.tonightWidget;
    if (tw == null || !mounted) return;
    try {
      final readable = await _readable();
      if (!mounted || readable.isEmpty) return;
      final tonight = _tonight(readable);
      final s = tonight.isNotEmpty ? tonight.first : readable.first;
      final settings = SettingsScope.maybeOf(context);
      final preview = _previewsFor(settings).of(s);
      final art = await _artFor(s.pack.id);
      if (!mounted) return;
      final name = settings?.child.heroName;
      await tw.show(
        storyKey: s.key,
        title: s.title,
        subtitle: [if (name != null) 'Para $name', '${s.minutes} min']
            .join(' · '),
        cover: StoryCover(
            story: s,
            preview: preview,
            artFor: (_) => SynchronousFuture(art)),
      );
    } catch (e) {
      debugPrint('Widget sin poner al día: $e');
    }
  }

  /// Tocaron el widget: se abre la ficha de ese cuento (o el inicio, si ya no está).
  Future<void> _openFromWidget(String? key) async {
    if (key == null || !mounted) return;
    final access = AccessScope.read(context);
    final child = SettingsScope.maybeOf(context)?.child;
    final catalog = (await _catalogFuture())
        .withAccess(hidden: access.hiddenStories)
        .forChild(heroName: child?.heroName, heroGender: child?.heroGender);
    if (!mounted) return;
    setState(() => _tab = 0);
    for (final s in catalog.stories) {
      if (s.key == key) {
        _openCatalogStory(s);
        return;
      }
    }
  }

  @override
  void dispose() {
    _widgetTaps?.cancel();
    if (widget.tonightWidget != null) {
      widget.shelf.removeListener(_syncWidget);
    }
    widget.feedback.pendingChanges.removeListener(_refreshPending);
    _homeScroll.dispose();
    super.dispose();
  }

  Future<void> _refreshPending() async {
    if (_pendingAnswered) return;
    final p = await widget.feedback.nextPending();
    if (mounted) setState(() => _pending = p);
  }

  /// Cuenta un cuento. Sin [replay] se usan los ajustes de ahora (edad, nombre y género del niño); al volver a
  /// contar uno guardado se usan los que tenía, para que salga el mismo.
  ///
  /// Un niño guardado con nombre pero sin género (de antes de que fuera obligatorio) se pregunta una vez.
  Future<void> _openStory(
    Pack pack, {
    required int? seed,
    required String? option,
    ShelfEntry? replay,
  }) async {
    final settings = SettingsScope.maybeOf(context);
    final child = settings?.child;
    if (replay == null &&
        child?.heroName != null &&
        child?.heroGender == null) {
      final gender = await askHeroGender(context, child!.heroName!);
      if (gender == null || !mounted) return;
      await settings!.updateChild(heroGender: gender);
      if (!mounted) return;
    }
    _tell(pack, seed: seed, option: option, replay: replay);
  }

  void _tell(
    Pack pack, {
    required int? seed,
    required String? option,
    ShelfEntry? replay,
    String? premiseId,
    StoryStart start = StoryStart.reader,
    StoryOptions? catalog,
    bool fixed = false,
    RecordedVoice? voice,
  }) {
    if (_pendingAnswered) {
      setState(() {
        _pendingAnswered = false;
        _pending = null;
      });
    }
    final child = SettingsScope.maybeOf(context)?.child;
    final age = replay != null
        ? replay.age
        : (catalog != null ? catalog.age : child?.age);
    final heroName = replay != null
        ? replay.heroName
        : (catalog != null ? catalog.heroName : child?.heroName);
    final heroGender = replay != null
        ? replay.heroGender
        : (catalog != null ? catalog.heroGender : child?.heroGender);
    // Un cuento del catálogo (o uno guardado que salió de él) se cuenta con su premisa; «otro cuento» vuelve al caldero.
    final premise = replay != null ? replay.premiseId : premiseId;
    final childId = replay?.childId ?? child?.id;
    final engine = StoryEngine(pack);
    final access = AccessScope.read(context);
    final hidden = {
      for (final r in access.hiddenStories)
        if (r.startsWith('${pack.id}:')) r.substring(pack.id.length + 1),
    };
    // Al contar uno guardado se usan las elecciones que se hicieron y no se pregunta; si no, se pregunta salvo
    // que la familia lo haya apagado para este niño. Un cuento del catálogo fijo nunca pregunta (se grabó sin
    // preguntas).
    final asks = replay == null && !fixed && (child?.asksQuestions ?? true);
    // Cada «otro cuento» usa una semilla nueva; el primero, la pedida (o la del reloj).
    var first = true;
    var current = premise;
    StoryRun next() {
      // Catálogo fijo: el cuento con sus opciones exactas (las de la grabación), y «otro cuento» es otro del
      // catálogo contado igual
      if (fixed) {
        final other = first ? null : _anotherFixed(pack, current);
        first = false;
        if (other == null) return engine.begin(catalog!);
        current = other.premise.id;
        return engine.begin(other.options());
      }
      final s = first && seed != null ? seed : widget.seedProvider();
      final p = first ? premise : null;
      first = false;
      return engine.begin(StoryOptions(
        seed: s,
        premiseId: p,
        valueId: option,
        age: age,
        heroName: heroName,
        heroGender: heroGender,
        choices: replay?.choices ?? const [],
        interactive: asks,
        excludedPremises: hidden,
      ));
    }

    final run = next();
    Navigator.of(context)
        .push(
      MaterialPageRoute<void>(
        builder: (_) => StoryPage(
          story: run.story,
          run: run,
          feedback: widget.feedback,
          shelf: widget.shelf,
          progress: _progress,
          packId: pack.id,
          option: option,
          premiseId: premise,
          start: start,
          age: age,
          heroName: heroName,
          heroGender: heroGender,
          childId: childId,
          art: _artFor(pack.id),
          animate: _animate,
          onAnother: () => next().toStory(),
          onAnotherRun: next,
          // Un cuento guardado que no es del catálogo fijo no sigue con «otro cuento» (sería uno inventado).
          canTellAnother: access.premium && !(widget.catalogOnly && !fixed),
          fixedCatalog: fixed,
          voice: voice,
        ),
      ),
    )
        .then((_) {
      // Al volver del cuento, arriba: ahí está la pregunta de cuánto les gustó y «Oír otra vez».
      if (_homeScroll.hasClients) _homeScroll.jumpTo(0);
    });
  }

  /// Vuelve a contar un cuento guardado con su propio paquete (puede no ser el que está abierto).
  Future<void> _replay(ShelfEntry e) async {
    final access = AccessScope.read(context);
    final premise = e.premiseId;
    if (!access.premium &&
        !(premise != null && access.isFree(e.packId, premise))) {
      await openPaywall(context, reason: '«${e.title}» es de la suscripción.');
      return;
    }
    final Pack pack;
    try {
      pack = await _packFor(e.packId);
    } catch (_) {
      return; // un paquete que ya no está en la app
    }
    if (!mounted) return;
    // Catálogo fijo: un cuento guardado que es del catálogo se vuelve a contar como tal (con su grabación), y
    // «otro cuento» sigue dentro del catálogo; nunca se inventa uno nuevo.
    if (widget.catalogOnly && premise != null) {
      final catalog =
          (await _catalogFuture()).withAccess(hidden: access.hiddenStories);
      if (!mounted) return;
      final match = [
        for (final s in catalog.stories)
          if (s.fixed && s.pack.id == e.packId && s.premise.id == premise) s,
      ];
      if (match.isNotEmpty) {
        final child = SettingsScope.maybeOf(context)?.child;
        _tellCatalog(match.first, match.first.options(childAge: child?.age));
        return;
      }
    }
    await _openStory(pack, seed: e.seed, option: e.option, replay: e);
  }

  /// La portada dibujada de la tarjeta de un paquete (vacía mientras carga o si aún no tiene arte).
  Widget _coverFor(PackInfo info) => FutureBuilder<(Pack, StageArt?)>(
        future: Future.wait([_packFor(info.id), _artFor(info.id)])
            .then((r) => (r[0] as Pack, r[1] as StageArt?)),
        builder: (context, snap) => snap.data == null
            ? const SizedBox.shrink()
            : packCover(snap.data!.$2, snap.data!.$1, cover: info.cover),
      );

  /// Ajustes se abre directo, sin la pregunta para adultos (decidido el 18-nov-2026, docs/36 §9).
  Future<void> _openSettings(Set<String> agesWithStories) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsPage(
          feedback: widget.feedback,
          bundle: widget.bundle,
          shelf: widget.shelf,
          progress: _progress,
          agesWithStories: agesWithStories,
          catalogOnly: widget.catalogOnly,
        ),
      ),
    );
    _refreshPending();
  }

  /// Elegir a otro niño (sin pedir la pregunta de adultos: cambiar de niño no cambia nada importante).
  Future<void> _switchChild() async {
    final settings = SettingsScope.maybeOf(context);
    if (settings == null) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Palette.card,
      builder: (context) => SafeArea(
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Text('¿Para quién es el cuento?',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge!
                      .copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              for (var i = 0; i < settings.profiles.length; i++)
                ListTile(
                  key: Key('switch-${settings.profiles[i].id}'),
                  leading: ChildAvatar(profile: settings.profiles[i], index: i),
                  title: Text(settings.profiles[i].label(i)),
                  trailing: i == settings.activeIndex
                      ? const Icon(Icons.check_circle, color: Palette.amber)
                      : null,
                  onTap: () {
                    settings.selectChild(i);
                    Navigator.pop(context);
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // Se vuelve a dibujar al cambiar de niño; el estante enseña solo los cuentos del activo.
    final settings = SettingsScope.watch(context);
    widget.shelf.viewer = settings?.child.id;
    return Scaffold(
      body: NightBackground(
        child: SafeArea(
          bottom: false,
          child: FutureBuilder<Pack>(
            future: _packFor(settings?.packId ?? defaultPackId),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No se pudieron abrir los cuentos.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: text.bodyLarge,
                    ),
                  ),
                );
              }
              final pack = snapshot.data;
              if (pack == null) {
                return const Center(child: CircularProgressIndicator());
              }
              return Column(
                children: [
                  _TopBar(
                    onPlan: _openPlan,
                    onSettings: () => _openSettings(pack.agesWithStories),
                    settings: settings,
                    onSwitchChild: _switchChild,
                  ),
                  Expanded(
                    child: switch (_tab) {
                      0 => _homeTab(pack),
                      1 => FutureBuilder<StoryCatalog>(
                          future: _catalogFuture(),
                          builder: (context, snap) {
                            final catalog = snap.data;
                            if (catalog == null) {
                              return const Center(
                                  child: CircularProgressIndicator());
                            }
                            final access = AccessScope.of(context);
                            return ExploreTab(
                              isLocked: (s) =>
                                  !access.canRead(s.pack.id, s.premise.id),
                              catalog: catalog
                                  .withAccess(
                                    hidden: access.hiddenStories,
                                    free: access.premium
                                        ? const {}
                                        : access.freeStories,
                                  )
                                  .forChild(
                                    heroName: settings?.child.heroName,
                                    heroGender: settings?.child.heroGender,
                                  ),
                              previews: _previewsFor(settings),
                              artFor: _artFor,
                              onOpen: _openCatalogStory,
                              onPacks: _openPacks,
                              onRadio: () => _radio(catalog),
                            );
                          },
                        ),
                      2 => MyStoriesTab(
                          shelf: widget.shelf,
                          onOpen: _replay,
                          onPlayAll: _playFavorites,
                        ),
                      _ => ProgressTab(
                          progress: _progress,
                          childId: settings?.child.id,
                          childName: settings?.child.heroName,
                        ),
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Palette.skyTop,
        indicatorColor: Palette.amber,
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.nightlight_outlined),
            selectedIcon: Icon(Icons.nightlight, color: Palette.amberDark),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore, color: Palette.amberDark),
            label: 'Explorar',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite, color: Palette.amberDark),
            label: 'Mis cuentos',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events, color: Palette.amberDark),
            label: 'Premios',
          ),
        ],
      ),
    );
  }

  Widget _homeTab(Pack pack) {
    final text = Theme.of(context).textTheme;
    final pending = _pending;
    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _homeScroll,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            children: [
              FutureBuilder<StageArt?>(
                future: _artFor(pack.id),
                builder: (context, art) => HeroBanner(
                  art: art.data,
                  pack: pack,
                  cover: packInfo(pack.id).cover,
                  greeting: SettingsScope.maybeOf(context)?.child.heroName ==
                          null
                      ? '¡Hola! ¿Qué cuento\nquieres esta noche?'
                      : '¡Hola, ${SettingsScope.maybeOf(context)!.child.heroName}!\n¿Qué cuento quieres?',
                  heroGender: SettingsScope.maybeOf(context)?.child.heroGender,
                  animate: _animate,
                ),
              ),
              if (pending != null) ...[
                const SizedBox(height: 18),
                RatingCard(
                  key: ValueKey('pending-${pending.recipe.seed}'),
                  title: '¿Cuánto les gustó «${pending.label}»?',
                  onRate: (v) {
                    _pendingAnswered = true;
                    _pendingRating = widget.feedback.rate(pending.recipe, v);
                  },
                  onDone: (reasons) async {
                    final id = await _pendingRating;
                    if (id != null && reasons.isNotEmpty) {
                      await widget.feedback.setReasons(id, reasons);
                    }
                    await widget.feedback.flush();
                  },
                  onSkip: () async {
                    await widget.feedback.dismissPending(pending.recipe);
                    _refreshPending();
                  },
                ),
              ],
              // Sin la suscripción, la oferta a la vista (justo debajo del saludo, sin entrar en ajustes)
              if (!AccessScope.of(context).premium) ...[
                const SizedBox(height: 16),
                _TrialCard(onTap: () => openPaywall(context)),
              ],
              ListenableBuilder(
                listenable: widget.shelf,
                builder: (context, _) {
                  final last = widget.shelf.recent.isEmpty
                      ? null
                      : widget.shelf.recent.first;
                  if (last == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 22),
                    child: _ContinueCard(
                      entry: last,
                      onTap: () => _replay(last),
                    ),
                  );
                },
              ),
              _news(),
              _recommended(),
              // El holograma, a la vista (antes quedaba al final y casi nadie llegaba)
              const SizedBox(height: 18),
              _GuideCard(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => HologramGuidePage(bundle: widget.bundle),
                  ),
                ),
              ),
              const SizedBox(height: 26),
              Text('Cuentos para aprender',
                  key: const Key('home-morals-title'),
                  style:
                      text.titleLarge!.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('Elige uno o toca «Contar uno» y la app elige por ti.',
                  style: text.bodyMedium!.copyWith(color: Palette.mutedText)),
              _moralShelves(pack),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Palette.skyLow.withValues(alpha: 0), Palette.skyLow],
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 64,
                  child: FilledButton.icon(
                    onPressed: () => _create(pack),
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(32)),
                      textStyle: text.titleLarge!
                          .copyWith(fontWeight: FontWeight.w800),
                    ),
                    icon: const Icon(Icons.auto_stories, size: 28),
                    // Con letra grande en un teléfono estrecho se encoge (no se corta)
                    label: const FittedBox(
                        fit: BoxFit.scaleDown, child: Text('Contar un cuento')),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Con su nombre escrito: un dado solo no se entiende
              SizedBox(
                width: 108,
                height: 64,
                child: FilledButton.tonal(
                  key: const Key('home-surprise'),
                  onPressed: _surprise,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24)),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.shuffle_rounded, size: 24),
                        const SizedBox(height: 2),
                        Text('Sorpréndeme',
                            style: text.labelLarge!
                                .copyWith(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Avisos que la familia aún no cerró.
  Widget _news() {
    final settings = SettingsScope.maybeOf(context);
    final items = [
      for (final n in newsItems)
        if (!(settings?.dismissedNews.contains(n.id) ?? false)) n,
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: NewsCarousel(
        items: items,
        onDismiss: (n) => settings?.dismissNews(n.id),
        onAction: (n) {
          switch (n.action) {
            case NewsAction.explore:
              setState(() => _tab = 1);
            case NewsAction.packs:
              _openPacks();
            case NewsAction.none:
              break;
          }
        },
      ),
    );
  }

  /// «Recomendado para Ana»: el cuento de esta noche en grande y dos más.
  Widget _recommended() {
    final text = Theme.of(context).textTheme;
    final settings = SettingsScope.maybeOf(context);
    return FutureBuilder<StoryCatalog>(
      future: _catalogFuture(),
      builder: (context, snap) {
        final catalog = snap.data;
        if (catalog == null) return const SizedBox.shrink();
        final access = AccessScope.of(context);
        final visible = catalog.withAccess(hidden: access.hiddenStories);
        // Sin la suscripción se recomiendan los cuentos gratis (para que la prueba sea de verdad)
        final pool = access.premium
            ? visible
            : StoryCatalog([
                for (final s in visible.stories)
                  if (access.isFree(s.pack.id, s.premise.id)) s,
              ]);
        return ListenableBuilder(
          listenable: widget.shelf,
          builder: (context, _) {
            final child = settings?.child;
            final picks = recommend(
              pool.forChild(
                  heroName: child?.heroName, heroGender: child?.heroGender),
              childAge: child?.age,
              childId: child?.id,
              day: DateTime.now().toIso8601String().substring(0, 10),
              recent: [
                for (final e in widget.shelf.recent)
                  (
                    premiseId: e.premiseId,
                    packId: e.packId,
                    moralId: e.moralId
                  ),
              ],
            );
            if (picks.isEmpty) return const SizedBox.shrink();
            final previews = _previewsFor(settings);
            // Regalo de bienvenida: uno de la suscripción, elegido para este niño, abierto para siempre al tocarlo
            CatalogStory? gift;
            if (access.giftAvailable) {
              final locked = StoryCatalog([
                for (final s in visible.stories)
                  if (!access.isFree(s.pack.id, s.premise.id)) s,
              ]);
              final g = recommend(
                locked.forChild(
                    heroName: child?.heroName, heroGender: child?.heroGender),
                childAge: child?.age,
                childId: child?.id,
                day: 'regalo',
                recent: const [],
              );
              gift = g.isEmpty ? null : g.first;
            }
            final name = child?.heroName;
            return Padding(
              padding: const EdgeInsets.only(top: 22),
              child: Column(
                key: const Key('home-recommended'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                      name == null
                          ? 'El cuento de esta noche'
                          : 'Para $name, esta noche',
                      style: text.titleLarge!
                          .copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  StoryCard(
                    story: picks.first,
                    preview: previews.of(picks.first),
                    artFor: _artFor,
                    coverHeight: 170,
                    onTap: () => _openCatalogStory(picks.first),
                  ),
                  if (gift != null) ...[
                    const SizedBox(height: 14),
                    _GiftCard(
                      title: gift.title,
                      onTap: () async {
                        final g = gift!;
                        await access.claimGift(g.pack.id, g.premise.id);
                        if (mounted) _openCatalogStory(g);
                      },
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// Una fila por enseñanza con todos sus cuentos (primero los que pueden leer y los del paquete abierto).
  Widget _moralShelves(Pack pack) => FutureBuilder<StoryCatalog>(
        future: _catalogFuture(),
        builder: (context, snap) {
          final catalog = snap.data;
          if (catalog == null) return const SizedBox(height: 200);
          final access = AccessScope.of(context);
          final settings = SettingsScope.maybeOf(context);
          final child = settings?.child;
          final visible = catalog
              .withAccess(hidden: access.hiddenStories)
              .forChild(
                  heroName: child?.heroName, heroGender: child?.heroGender);
          final previews = _previewsFor(settings);
          bool locked(CatalogStory s) =>
              !access.canRead(s.pack.id, s.premise.id);
          final morals = <String, Moral>{};
          for (final s in visible.stories) {
            if (s.moral != null) {
              morals.putIfAbsent(s.moral!.id, () => s.moral!);
            }
          }
          int rank(CatalogStory s) =>
              (locked(s) ? 2 : 0) + (s.pack.id == pack.id ? 0 : 1);
          // Primero las enseñanzas con cuentos que ya pueden leer (sin la suscripción, las de los gratis)
          int open(Moral m) => visible.stories
              .where((s) => s.moral?.id == m.id && !locked(s))
              .length;
          final first = [
            for (final m in morals.values)
              if (open(m) > 0) m
          ];
          final sorted = [
            ...first,
            for (final m in morals.values)
              if (!first.contains(m)) m
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final m in sorted)
                ...() {
                  final indexed = [
                    for (final s in visible.stories)
                      if (s.moral?.id == m.id) s,
                  ];
                  final stories = [...indexed]..sort((a, b) {
                      final c = rank(a).compareTo(rank(b));
                      return c != 0
                          ? c
                          : indexed.indexOf(a).compareTo(indexed.indexOf(b));
                    });
                  return [
                    const SizedBox(height: 22),
                    MoralShelf(
                      moralId: m.id,
                      name: m.name,
                      stories: stories,
                      previews: previews,
                      artFor: _artFor,
                      isLocked: locked,
                      onOpen: _openCatalogStory,
                      onTell: () => _tellMoral(pack, m.id, m.name),
                      onSeeAll: () =>
                          Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => CategoryPage(
                          isLocked: locked,
                          category: CatalogCategory(
                            id: 'moral:${m.id}',
                            title: m.name,
                            emoji: '',
                            stories: stories,
                          ),
                          previews: previews,
                          artFor: _artFor,
                          onOpen: _openCatalogStory,
                        ),
                      )),
                    ),
                  ];
                }(),
            ],
          );
        },
      );
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.onPlan,
    required this.onSettings,
    required this.onSwitchChild,
    this.settings,
  });

  /// Suscribirse (sin la suscripción) o ver «Mi plan» (con ella).
  final VoidCallback onPlan;
  final VoidCallback onSettings;
  final VoidCallback onSwitchChild;
  final AppSettings? settings;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final premium = AccessScope.of(context).premium;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
      child: Row(
        children: [
          const Icon(Icons.auto_stories, color: Palette.amber, size: 26),
          const SizedBox(width: 8),
          Expanded(
            child: Text(appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleLarge!.copyWith(
                    fontWeight: FontWeight.w800, color: Palette.cream)),
          ),
          if (settings != null && settings!.profiles.length > 1)
            IconButton(
              key: const Key('child-switch'),
              tooltip: 'Cambiar de niño',
              onPressed: onSwitchChild,
              icon: ChildAvatar(
                profile: settings!.child,
                index: settings!.activeIndex,
                radius: 15,
              ),
            ),
          // La corona: sin la suscripción, en dorado y lleva a los planes; con ella, a «Mi plan»
          IconButton(
            key: const Key('top-plan'),
            tooltip: premium ? 'Mi plan' : 'Suscribirme',
            onPressed: onPlan,
            style: premium
                ? null
                : IconButton.styleFrom(
                    backgroundColor: Palette.amber,
                    foregroundColor: const Color(0xFF3A2606)),
            icon: Icon(Icons.workspace_premium,
                color: premium ? Palette.amber : null),
          ),
          IconButton(
            key: const Key('share-app'),
            tooltip: 'Recomendar a un amigo',
            onPressed: () => shareApp(context),
            icon: const Icon(Icons.ios_share),
          ),
          IconButton(
            key: const Key('open-settings'),
            tooltip: 'Ajustes para adultos',
            onPressed: onSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.entry, required this.onTap});

  final ShelfEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final style = MoralStyle.of(entry.moralId);
    return Material(
      color: Palette.card,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration:
                    BoxDecoration(color: style.color, shape: BoxShape.circle),
                child: Icon(style.icon, color: const Color(0xFF1B1233)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Oír otra vez',
                        style:
                            text.labelMedium!.copyWith(color: Palette.amber)),
                    Text(entry.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium!
                            .copyWith(fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              const Icon(Icons.replay_circle_filled,
                  color: Palette.amber, size: 38),
            ],
          ),
        ),
      ),
    );
  }
}

/// Invitación a armar el holograma en casa (justo después del cuento de esta noche); lleva a la guía y al PDF.
class _GuideCard extends StatelessWidget {
  const _GuideCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      key: const Key('guide-card'),
      color: Palette.cardSoft,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                    color: Palette.teal, shape: BoxShape.circle),
                child: const Icon(Icons.view_in_ar, color: Color(0xFF06322C)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Holograma en casa',
                        style: text.titleMedium!
                            .copyWith(fontWeight: FontWeight.w800)),
                    Text(
                        'Mira los cuentos flotar en el aire. Se arma con un adulto.',
                        style: text.bodyMedium!
                            .copyWith(color: Palette.mutedText)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Palette.amber),
            ],
          ),
        ),
      ),
    );
  }
}

/// Regalo de bienvenida: un cuento de la suscripción que queda abierto para siempre al tocarlo (una sola vez).
class _GiftCard extends StatelessWidget {
  const _GiftCard({required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      key: const Key('gift-card'),
      color: const Color(0xFF3B2A6E),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                    color: Color(0xFFFFA8D2), shape: BoxShape.circle),
                child:
                    const Icon(Icons.card_giftcard, color: Color(0xFF3A0626)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Un cuento de regalo',
                        style: text.titleMedium!
                            .copyWith(fontWeight: FontWeight.w800)),
                    Text('Toca y «$title» es suyo para siempre',
                        style: text.bodySmall!.copyWith(color: Palette.cream)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Color(0xFFFFA8D2)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Invitación a la prueba gratis (para el adulto: la compra la autoriza la cuenta de la tienda).
class _TrialCard extends StatelessWidget {
  const _TrialCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const ink = Color(0xFF2A1A05);
    return Material(
      key: const Key('trial-card'),
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFD98A), Color(0xFFF5A84B)],
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Row(
              children: [
                const Icon(Icons.workspace_premium, color: ink, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Todos los cuentos, 7 días gratis',
                          style: text.titleMedium!.copyWith(
                              fontWeight: FontWeight.w800, color: ink)),
                      Text(
                          'Con precio de lanzamiento. Cancelas cuando quieras.',
                          style: text.bodySmall!
                              .copyWith(color: ink.withValues(alpha: 0.8))),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const Key('trial-card-try'),
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: ink,
                    foregroundColor: Palette.cream,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Probar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
