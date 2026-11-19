import 'dart:async';

import 'package:caldero_app/src/app.dart';
import 'package:caldero_app/src/catalog/story_detail_page.dart';
import 'package:caldero_app/src/feedback/feedback_service.dart';
import 'package:caldero_app/src/feedback/feedback_store.dart';
import 'package:caldero_app/src/shelf/story_shelf.dart';
import 'package:caldero_app/src/store/access.dart';
import 'package:caldero_app/src/widget/tonight_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'file_bundle.dart';

class _FakeWidget implements TonightWidget {
  final shown = <({String key, String title, String subtitle})>[];
  final _taps = StreamController<String?>.broadcast();
  String? launched;

  @override
  Future<void> show({
    required String storyKey,
    required String title,
    required String subtitle,
    required Widget cover,
  }) async =>
      shown.add((key: storyKey, title: title, subtitle: subtitle));

  @override
  Future<String?> launchedWith() async => launched;

  @override
  Stream<String?> get taps => _taps.stream;

  void tap(String key) => _taps.add(key);
}

void main() {
  test('el enlace del widget trae el cuento', () {
    expect(storyFrom(Uri.parse('mininoches://tonight?story=mar%3Agalletas')),
        'mar:galletas');
    expect(storyFrom(Uri.parse('mininoches://tonight')), isNull);
    expect(storyFrom(Uri.parse('mininoches://otra?story=x')), isNull);
    expect(storyFrom(null), isNull);
  });

  Future<AccessService> openApp(WidgetTester tester, _FakeWidget w) async {
    tester.view
      ..physicalSize = const Size(1080, 2340)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final access = AccessService(MemoryShelfStore());
    await tester.pumpWidget(CalderoApp(
      bundle: FileBundle(),
      seedProvider: () => 3,
      feedback: FeedbackService(store: MemoryFeedbackStore()),
      shelf: StoryShelf(MemoryShelfStore()),
      access: access,
      animateArt: false,
      tonightWidget: w,
    ));
    await tester.pumpAndSettle();
    return access;
  }

  testWidgets('el widget recibe el cuento de esta noche, uno que pueden leer',
      (tester) async {
    final w = _FakeWidget();
    final access = await openApp(tester, w);
    expect(w.shown, isNotEmpty);
    final s = w.shown.last;
    final [pack, premise] = s.key.split(':');
    expect(access.canRead(pack, premise), isTrue);
    expect(s.title, isNotEmpty);
    expect(s.subtitle, contains('min'));
  });

  testWidgets('al tocar el widget se abre la ficha de ese cuento',
      (tester) async {
    final w = _FakeWidget();
    await openApp(tester, w);
    w.tap(w.shown.last.key);
    await tester.pumpAndSettle();
    expect(find.byType(StoryDetailPage), findsOneWidget);
  });

  testWidgets('si la app se abrió desde el widget, entra directo a la ficha',
      (tester) async {
    final first = _FakeWidget();
    await openApp(tester, first);
    final key = first.shown.last.key;
    await tester.pumpWidget(const SizedBox());
    final w = _FakeWidget()..launched = key;
    await openApp(tester, w);
    expect(find.byType(StoryDetailPage), findsOneWidget);
  });
}
