import 'dart:convert';
import 'dart:io';

import 'package:caldero_app/src/brand.dart';
import 'package:caldero_app/src/app.dart';
import 'package:caldero_app/src/art/story_stage.dart';
import 'package:caldero_app/src/pack_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:caldero_app/src/feedback/feedback_service.dart';
import 'package:caldero_app/src/feedback/feedback_store.dart';

import 'file_bundle.dart';

final _bundle = FileBundle();

/// Un bundle al que le falta todo el arte (para comprobar que el cuento se lee igual).
class _NoArtBundle extends FileBundle {
  @override
  Future<ByteData> load(String key) => key.startsWith('assets/art/')
      ? Future.error(FlutterError('sin arte'))
      : super.load(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) =>
      key.startsWith('assets/art/')
          ? Future.error(FlutterError('sin arte'))
          : super.loadString(key, cache: cache);
}

FeedbackService _feedback() => FeedbackService(store: MemoryFeedbackStore());

void main() {
  /// El cuento está en un ListView perezoso: hay que desplazarse para construir el final.
  // Los cuentos del catálogo para 9 a 12 años son largos: hay que dejar desplazarse bastante.
  Future<void> scrollTo(WidgetTester tester, Finder finder) =>
      tester.scrollUntilVisible(finder, 300, maxScrolls: 300);

  /// Tamaño de un teléfono: el inicio está pensado para verse sin desplazarse.
  void phone(WidgetTester tester) {
    tester.view
      ..physicalSize = const Size(412, 915)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> openApp(WidgetTester tester, {int seed = 3}) async {
    phone(tester);
    await tester.pumpWidget(CalderoApp(
        bundle: _bundle,
        seedProvider: () => seed,
        feedback: _feedback(),
        animateArt: false));
    await tester.pumpAndSettle();
  }

  testWidgets('muestra una fila de cuentos por enseñanza', (tester) async {
    await openApp(tester);
    expect(find.text(appName), findsOneWidget);
    expect(find.byKey(const Key('home-surprise')), findsOneWidget);
    for (final id in ['honestidad', 'generosidad', 'valentia']) {
      final shelf = find.byKey(Key('moral-shelf-$id'));
      await tester.scrollUntilVisible(shelf, 300,
          scrollable: find.byType(Scrollable).first);
      expect(shelf, findsOneWidget);
      expect(find.byKey(Key('tell-moral-$id')), findsOneWidget);
    }
  });

  testWidgets('crea un cuento con la enseñanza elegida', (tester) async {
    await openApp(tester);
    await tester.scrollUntilVisible(
        find.byKey(const Key('tell-moral-honestidad')), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byKey(const Key('tell-moral-honestidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tell-moral-honestidad')));
    await tester.pumpAndSettle();

    // El héroe del pack medieval es siempre Aldo o Mara (aparece en alguna escena, aunque la primera sea de otro).
    await scrollTo(tester, find.textContaining(RegExp('Aldo|Mara')));
    await scrollTo(tester, find.text('Enseñanza'));
    expect(find.text('Enseñanza'), findsOneWidget);
    // La enseñanza que se muestra es la del pack (no un texto escrito aquí, que se quedaría viejo).
    final pack =
        jsonDecode(File('assets/packs/medieval/pack.json').readAsStringSync())
            as Map<String, Object?>;
    // Cada cuento termina con su propia enseñanza («lesson» de su premisa), escrita a partir de lo que pasó en él
    final lessons = {
      for (final p in (pack['premises']! as List).cast<Map<String, Object?>>())
        if (p['value'] == 'honestidad') p['lesson'] as String,
    };
    expect(find.byWidgetPredicate((w) => w is Text && lessons.contains(w.data)),
        findsOneWidget);
  });

  testWidgets('cada escena del cuento lleva su dibujo animado', (tester) async {
    await openApp(tester);
    await tester.scrollUntilVisible(
        find.byKey(const Key('tell-moral-valentia')), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byKey(const Key('tell-moral-valentia')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tell-moral-valentia')));
    await tester.pumpAndSettle();
    expect(find.byType(StoryStage), findsWidgets);
    expect(
        find.bySemanticsLabel('Ilustración animada del cuento'), findsWidgets);
  });

  testWidgets('si el arte no carga, el cuento se lee igual (solo texto)',
      (tester) async {
    phone(tester);
    await tester.pumpWidget(CalderoApp(
        bundle: _NoArtBundle(),
        seedProvider: () => 3,
        feedback: _feedback(),
        animateArt: false));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.byKey(const Key('tell-moral-honestidad')), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byKey(const Key('tell-moral-honestidad')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tell-moral-honestidad')));
    await tester.pumpAndSettle();
    expect(find.byType(StoryStage), findsNothing);
    expect(find.textContaining(RegExp('Aldo|Mara')), findsWidgets);
  });

  testWidgets('«Contar otro cuento» cambia el cuento y conserva la enseñanza',
      (tester) async {
    var seed = 3;
    phone(tester);
    // Con el catálogo fijo apagado: el caldero crea otro cuento de la misma enseñanza (con el catálogo fijo,
    // «otro cuento» es otro del catálogo: ver catalog_only_test.dart)
    await tester.pumpWidget(CalderoApp(
        bundle: _bundle,
        seedProvider: () => seed++,
        feedback: _feedback(),
        animateArt: false,
        catalogOnly: false));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.byKey(const Key('tell-moral-valentia')), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byKey(const Key('tell-moral-valentia')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tell-moral-valentia')));
    await tester.pumpAndSettle();

    String storyText() => tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .join('|');
    final first = storyText();

    /// Si el cuento trae una pregunta, se contesta («Elige por nosotros») para llegar a la enseñanza.
    Future<void> answerIfAsked() async {
      final forMe = find.byKey(const Key('choice-for-me'));
      await tester.scrollUntilVisible(
        find.text('Contar otro cuento'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      if (forMe.evaluate().isNotEmpty) {
        await tester.ensureVisible(forMe);
        await tester.tap(forMe);
        await tester.pumpAndSettle();
      }
    }

    await answerIfAsked();
    final another = find.text('Contar otro cuento');
    await tester.scrollUntilVisible(
      another,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(another);
    await tester.pumpAndSettle();

    expect(storyText(), isNot(first));
    await answerIfAsked();
    await scrollTo(tester, find.text('Enseñanza'));
    // Sigue siendo un cuento de valentía: termina con la enseñanza propia de alguno de ellos
    final pack =
        jsonDecode(File('assets/packs/medieval/pack.json').readAsStringSync())
            as Map<String, Object?>;
    final lessons = {
      for (final p in (pack['premises']! as List).cast<Map<String, Object?>>())
        if (p['value'] == 'valentia') p['lesson'] as String,
    };
    expect(find.byWidgetPredicate((w) => w is Text && lessons.contains(w.data)),
        findsOneWidget);
  });

  testWidgets('«Sorpréndeme» también genera un cuento', (tester) async {
    await openApp(tester, seed: 11);
    await tester.tap(find.text('Contar un cuento'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Enseñanza'));
    expect(find.text('Enseñanza'), findsOneWidget);
  });

  testWidgets('el pack gratuito está declarado como asset de la app',
      (tester) async {
    // rootBundle hace E/S real: se ejecuta fuera del reloj simulado.
    final pack = await tester.runAsync(() => loadPack(rootBundle));
    expect(pack!.id, 'medieval');
    expect(pack.morals, isNotEmpty);
  });

  testWidgets('el taller de personajes no sale en la versión de las tiendas',
      (tester) async {
    await openApp(tester);
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    // Es una herramienta interna: solo en las compilaciones de prueba (MININOCHES_DEV)
    expect(find.byKey(const Key('open-workshop'), skipOffstage: false),
        findsNothing);
    expect(find.text('Taller de personajes (prueba)', skipOffstage: false),
        findsNothing);
  });
}
