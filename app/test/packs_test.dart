import 'dart:io';

import 'package:caldero_app/src/app.dart';
import 'package:caldero_app/src/audio/ambience.dart';
import 'package:caldero_app/src/feedback/feedback_service.dart';
import 'package:caldero_app/src/feedback/feedback_store.dart';
import 'package:caldero_app/src/home_page.dart';
import 'package:caldero_app/src/settings/app_settings.dart';
import 'package:caldero_app/src/shelf/story_shelf.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'file_bundle.dart';

final _bundle = FileBundle();

FeedbackService _feedback() => FeedbackService(store: MemoryFeedbackStore());

void main() {
  test(
      'la app recuerda el paquete abierto (y vuelve al medieval al borrarlo todo)',
      () async {
    final store = MemorySettingsStore();
    final a = AppSettings(store);
    await a.load();
    expect(a.packId, 'medieval');
    expect(store.value, isNot(contains('paquete')),
        reason: 'el de siempre no hace falta guardarlo');
    await a.setPack('mar');
    final b = AppSettings(store);
    await b.load();
    expect(b.packId, 'mar');
    expect(b.exportJson()['paquete'], 'mar');
    await b.resetAll();
    expect(b.packId, 'medieval');
  });

  test(
      'cada paquete suena a lo suyo: el mar, a olas; la aldea, a estrellas (y el archivo existe)',
      () {
    expect(ambienceAsset('medieval'), 'audio/ambient.ogg');
    expect(ambienceAsset(null), 'audio/ambient.ogg');
    expect(ambienceAsset('mar'), 'audio/ambient_mar.m4a');
    expect(ambienceAsset('cosmos'), 'audio/ambient_cosmos.m4a');
    for (final path in {...packAmbience.values, 'audio/ambient.ogg'}) {
      expect(File('assets/$path').existsSync(), isTrue, reason: path);
    }
  });

  group('varios paquetes', () {
    Future<StoryShelf> openApp(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(1080, 2340)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final shelf = StoryShelf(MemoryShelfStore());
      await tester.pumpWidget(CalderoApp(
        bundle: _bundle,
        seedProvider: () =>
            1, // con la 1 «Sorpréndeme» caía en una enseñanza sin cuentos
        feedback: _feedback(),
        shelf: shelf,
        animateArt: false,
      ));
      await tester.pumpAndSettle();
      return shelf;
    }

    AppSettings settingsOf(WidgetTester tester) =>
        SettingsScope.maybeOf(tester.element(find.byType(HomePage)))!;

    Future<void> openPack(WidgetTester tester, String name) async {
      await goToPacks(tester);
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
    }

    testWidgets(
        'abrir el Mar de las Estrellas cuenta sus cuentos; uno guardado se vuelve a contar con su paquete',
        (tester) async {
      final shelf = await openApp(tester);
      await openPack(tester, 'Mar de las Estrellas');
      expect(settingsOf(tester).packId, 'mar');
      expect(find.text('Contar un cuento'), findsOneWidget);
      // Se elige una enseñanza del paquete y sale su cuento
      await tester.scrollUntilVisible(
          find.byKey(const Key('tell-moral-amistad')), 300,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.byKey(const Key('tell-moral-amistad')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tell-moral-amistad')));
      await tester.pumpAndSettle();
      // Un cuento de amistad del Mar de las Estrellas
      final told = shelf.recent.first;
      expect(told.packId, 'mar');
      expect(told.moralId, 'amistad');
      expect(find.text(told.title), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Con el medieval abierto, el cuento pirata guardado sigue siendo pirata
      await openPack(tester, 'Reino de la Luna');
      expect(settingsOf(tester).packId, 'medieval');
      await tester.tap(find.text('Mis cuentos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(told.title).first);
      await tester.pumpAndSettle();
      expect(find.text(told.title), findsWidgets);
      expect(shelf.recent.first.packId, 'mar');
      expect(shelf.recent.first.key, told.key);
    });

    testWidgets('en «Paquetes» el abierto lleva su marca', (tester) async {
      await openApp(tester);
      await openPack(tester, 'Mar de las Estrellas');
      await goToPacks(tester);
      expect(find.byKey(const Key('pack-open-mar')), findsOneWidget);
      expect(find.byKey(const Key('pack-open-medieval')), findsNothing);
    });
  });
}

/// Los paquetes ahora se abren desde «Explorar» › «Ver todos los paquetes».
Future<void> goToPacks(WidgetTester tester) async {
  await tester.tap(find.text('Explorar'));
  await tester.pumpAndSettle();
  final button = find.byKey(const Key('explore-packs'));
  await tester.scrollUntilVisible(button, 300,
      scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}
