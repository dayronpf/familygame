import 'dart:io';
import 'dart:ui' as ui;

import 'package:caldero_app/src/app.dart';
import 'package:caldero_app/src/feedback/feedback_service.dart';
import 'package:caldero_app/src/feedback/feedback_store.dart';
import 'package:caldero_app/src/shelf/story_shelf.dart';
import 'package:caldero_app/src/store/access.dart';
import 'package:caldero_app/src/store/my_plan_page.dart';
import 'package:caldero_app/src/store/welcome_premium_page.dart';
import 'package:caldero_app/src/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'file_bundle.dart';

class _Api implements StoreApi {
  @override
  Future<({String etag, Map<String, Object?> body})?> catalog(
          String? etag) async =>
      null;
  @override
  Future<Entitlement?> entitlement(String installId) async => null;
  @override
  Future<StoreResult> redeem(String installId, String code) async =>
      const StoreResult(StoreOutcome.invalid);
  @override
  Future<StoreResult> verify({
    required String installId,
    required String platform,
    required String productId,
    String? purchaseToken,
    String? transactionId,
  }) async =>
      StoreResult(
          StoreOutcome.ok,
          Entitlement(
              premium: true,
              source: 'google',
              trial: true,
              autoRenewing: true,
              expiresAt: DateTime.now().add(const Duration(days: 7))));
}

/// Herramienta de revisión, no una prueba: capturas del inicio nuevo, Ajustes, «Mi plan» y la bienvenida.
///   UI_OUT=/tmp/ui FLUTTER_FONTS=… flutter test test/plan_shots_manual_test.dart
void main() {
  final out = Platform.environment['UI_OUT'];

  Future<void> loadFonts() async {
    final dir = Platform.environment['FLUTTER_FONTS']!;
    Future<ByteData> bytes(String f) async => ByteData.sublistView(
        Uint8List.fromList(File('$dir/$f').readAsBytesSync()));
    final roboto = FontLoader('Roboto')
      ..addFont(bytes('Roboto-Regular.ttf'))
      ..addFont(bytes('Roboto-Medium.ttf'))
      ..addFont(bytes('Roboto-Bold.ttf'));
    await roboto.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(bytes('MaterialIcons-Regular.otf'));
    await icons.load();
  }

  testWidgets('capturas de compras y ajustes', (tester) async {
    await tester.runAsync(loadFonts);
    tester.view
      ..physicalSize = const Size(412 * 2, 892 * 2)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    Directory(out!).createSync(recursive: true);
    final boundary = GlobalKey();
    Future<void> shot(String name) async {
      await tester.runAsync(() async {
        final b = boundary.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
        final image = await b.toImage(pixelRatio: 1);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$out/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
    }

    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 200));
    }

    final access =
        AccessService(MemoryShelfStore(), api: _Api(), devAvailable: false);
    await access.load();
    await tester.pumpWidget(RepaintBoundary(
      key: boundary,
      child: CalderoApp(
        bundle: FileBundle(),
        feedback: FeedbackService(store: MemoryFeedbackStore()),
        shelf: StoryShelf(MemoryShelfStore()),
        access: access,
        seedProvider: () => 7,
        animateArt: false,
      ),
    ));
    await settle();
    await shot('p01_home_top');
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await settle();
    await shot('p02_home_shelves');
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await settle();
    await shot('p03_home_shelves_b');
    await tester.tap(find.byKey(const Key('open-settings')));
    await settle();
    await shot('p04_settings_top');
    await tester.drag(find.byType(ListView).first, const Offset(0, -1400));
    await settle();
    await shot('p05_settings_bottom');

    await access.verifyPurchase(
        platform: 'android', productId: 'x', purchaseToken: 't');
    await tester.pumpWidget(RepaintBoundary(
      key: boundary,
      child: AccessScope(
        access: access,
        child: MaterialApp(
            theme: nightTheme(), home: const WelcomePremiumPage(animate: false)),
      ),
    ));
    await settle();
    await shot('p06_welcome');
    await tester.pumpWidget(RepaintBoundary(
      key: boundary,
      child: AccessScope(
        access: access,
        child: MaterialApp(theme: nightTheme(), home: const MyPlanPage()),
      ),
    ));
    await settle();
    await shot('p07_my_plan');
  }, skip: out == null);
}
