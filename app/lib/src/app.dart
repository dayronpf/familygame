import 'dart:async';

import 'package:caldero_engine/caldero_engine.dart' show AgePremises;
import 'package:flutter/material.dart';
import 'recordings/family_recordings.dart';
import 'package:flutter/services.dart';

import 'art/story_stage.dart';
import 'content/remote_content.dart';
import 'feedback/feedback_service.dart';
import 'home_page.dart';
import 'narration/recorded_voice.dart';
import 'pack_loader.dart';
import 'seed.dart';
import 'settings/app_settings.dart';
import 'progress/reading_progress.dart';
import 'store/access.dart';
import 'store/paywall_page.dart';
import 'store/purchases.dart';
import 'shelf/story_shelf.dart';
import 'theme.dart';
import 'store/trial_offer_page.dart';
import 'ui/splash_page.dart';
import 'widget/tonight_widget.dart';
import 'ui/voice_services.dart';
import 'ui/wizard_page.dart';
import 'brand.dart';
import 'brand.dart' as brand show catalogOnly;

class CalderoApp extends StatefulWidget {
  const CalderoApp({
    super.key,
    required this.feedback,
    this.bundle,
    this.seedProvider = timeSeed,
    this.animateArt = true,
    this.shelf,
    this.progress,
    this.access,
    this.purchases,
    this.settings,
    this.voices = const VoiceServices(),
    this.showWizard = false,
    this.showSplash = false,
    this.splashMinimum = const Duration(milliseconds: 4200),
    this.splashSound,
    this.tonightWidget,
    this.recordings,
    this.recordedVoice = false,
    this.catalogOnly = brand.catalogOnly,
  });

  /// Carga la voz grabada de los cuentos del catálogo (docs/31, A6). La app real sí; las pruebas no (suenan con la
  /// voz del teléfono de mentira, como siempre).
  final bool recordedVoice;

  /// Lanzamiento: solo los cuentos del catálogo grabado (`brand.catalogOnly`; las pruebas lo pueden apagar).
  final bool catalogOnly;

  /// Si `false`, los dibujos de los cuentos no se animan (pruebas).
  final bool animateArt;

  /// Origen de los assets; por defecto el de la app.
  final AssetBundle? bundle;
  final SeedProvider seedProvider;
  final FeedbackService feedback;

  /// «Mis cuentos»; por defecto uno en memoria (la app real pasa el que se guarda en el teléfono).
  final StoryShelf? shelf;

  /// Progreso y premios de cada niño; por defecto en memoria (la app real pasa el que se guarda en el teléfono).
  final ReadingProgress? progress;

  /// Quién puede leer qué (cuentos gratis, suscripción, modo desarrollador). Por defecto todo abierto (pruebas).
  final AccessService? access;

  /// Compras con la tienda (la app real pasa la de Google Play; las pruebas, ninguna o una de mentira).
  final PurchaseGateway? purchases;

  /// Ajustes de la familia; por defecto unos en memoria (la app real pasa los que se guardan en el teléfono).
  final AppSettings? settings;

  /// Cómo se crean las voces (las pruebas ponen versiones mudas).
  final VoiceServices voices;

  /// Muestra el wizard la primera vez que se abre la app (si los ajustes no lo dan por hecho). Las pruebas no.
  final bool showWizard;

  /// Muestra la pantalla de bienvenida animada antes del inicio (la app real sí; las pruebas no).
  final bool showSplash;
  final Duration splashMinimum;

  /// El sonido de la bienvenida (la app de verdad; en las pruebas no suena nada).
  final SplashSound? splashSound;

  /// El widget «El cuento de esta noche» de la pantalla de inicio (nada en las pruebas).
  final TonightWidget? tonightWidget;

  /// Grabaciones de la familia (en las pruebas no hay: no se ofrece grabar).
  final FamilyRecordings? recordings;

  @override
  State<CalderoApp> createState() => _CalderoAppState();
}

class _CalderoAppState extends State<CalderoApp> {
  late final AssetBundle _bundle = widget.bundle ?? rootBundle;
  late final StoryShelf _shelf = widget.shelf ?? StoryShelf(MemoryShelfStore());
  late final ReadingProgress _progress =
      widget.progress ?? ReadingProgress(MemoryShelfStore());
  late final AccessService _access = widget.access ?? AccessService.open();
  late final AppSettings _settings =
      widget.settings ?? AppSettings(MemorySettingsStore());
  late bool _wizard = widget.showWizard && !_settings.wizardDone;
  late bool _splash = widget.showSplash;

  /// La oferta de la prueba gratis: una sola vez, justo al terminar el asistente (no al abrir la app otras veces).
  bool _offer = false;

  /// Voz grabada: ninguna hasta que se lea el manifiesto (mientras tanto, y si falla, la voz del teléfono).
  RecordedVoice _voice = RecordedVoice.none;
  late final Future<void> _voiceLoaded = _loadVoice();

  Future<void> _loadVoice() async {
    if (!widget.recordedVoice) return;
    final v = await RecordedVoice.load(_bundle, baseUrl: voiceBaseUrl());
    if (mounted) setState(() => _voice = v);
  }

  /// Si se borran los datos (Ajustes), el asistente de bienvenida vuelve a salir.
  void _showWizardAgain() {
    if (widget.showWizard && !_settings.wizardDone && !_wizard && mounted) {
      setState(() => _wizard = true);
    }
  }

  @override
  void initState() {
    super.initState();
    _access.load().then((_) => _access.refresh());
    unawaited(_voiceLoaded);
    _settings.addListener(_showWizardAgain);
  }

  @override
  void dispose() {
    _settings.removeListener(_showWizardAgain);
    super.dispose();
  }

  /// Se precarga el arte mientras suena el splash, para que el inicio ya esté listo al caer.
  late final Future<void> _ready = widget.showSplash
      ? Future.wait<void>([
          loadStageArt(_bundle).then((_) {}),
          _shelf.load(),
          _progress.load(),
          _voiceLoaded,
        ])
      : Future<void>.value();

  Widget _wizardPage() => FutureBuilder<Set<String>>(
        future: loadPack(_bundle)
            .then((p) => p.agesWithStories)
            .catchError((Object _) => const {'6-8'}),
        builder: (context, snap) => snap.data == null
            ? const SizedBox.expand()
            : WizardPage(
                settings: _settings,
                voices: widget.voices,
                agesWithStories: snap.data!,
                catalogOnly: widget.catalogOnly,
                onDone: () => setState(() {
                  _wizard = false;
                  _offer = widget.purchases != null && !_access.premium;
                }),
              ),
      );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: nightTheme(),
      // Sin animación (pruebas): las estrellitas y demás adornos se quedan quietos, como con «reducir movimiento».
      builder: (context, child) => SettingsScope(
        settings: _settings,
        voices: widget.voices,
        child: AccessScope(
          access: _access,
          child: PurchasesScope(
            purchases: widget.purchases,
            child: RecordedVoiceScope(
              voice: _voice,
              child: FamilyRecordingsScope(
                recordings: widget.recordings,
                child: widget.animateArt
                    ? child!
                    : MediaQuery(
                        data: MediaQuery.of(context)
                            .copyWith(disableAnimations: true),
                        child: child!,
                      ),
              ),
            ),
          ),
        ),
      ),
      home: Stack(
        children: [
          // Mientras suena el splash, el inicio se prepara debajo y no se lee con el lector de pantalla.
          ExcludeSemantics(
            excluding: _splash,
            child: _wizard
                ? _wizardPage()
                : _offer
                    ? TrialOfferPage(
                        onClose: () => setState(() => _offer = false))
                    : HomePage(
                        bundle: _bundle,
                        seedProvider: widget.seedProvider,
                        feedback: widget.feedback,
                        shelf: _shelf,
                        progress: _progress,
                        animateArt: widget.animateArt,
                        catalogOnly: widget.catalogOnly,
                        tonightWidget: widget.tonightWidget,
                      ),
          ),
          // El splash se desvanece al caer (en vez de desaparecer de golpe)
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              child: _splash
                  ? SplashPage(
                      key: const ValueKey('splash'),
                      ready: _ready,
                      minimum: widget.splashMinimum,
                      sound: widget.splashSound,
                      onFinished: () => setState(() => _splash = false),
                    )
                  : const SizedBox.shrink(key: ValueKey('home')),
            ),
          ),
        ],
      ),
    );
  }
}
