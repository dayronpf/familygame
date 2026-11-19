import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';

/// El widget de la pantalla de inicio «El cuento de esta noche» (docs/31, B10). La app le pasa el cuento elegido
/// para hoy cada vez que se abre (o cambia de niño); el widget solo lo enseña y, al tocarlo, abre su ficha.
abstract class TonightWidget {
  /// Guarda el cuento de esta noche y pide al teléfono que redibuje el widget.
  Future<void> show({
    required String storyKey,
    required String title,
    required String subtitle,
    required Widget cover,
  });

  /// El cuento con el que se abrió la app desde el widget (si se abrió así).
  Future<String?> launchedWith();

  /// Los toques al widget con la app ya abierta.
  Stream<String?> get taps;
}

/// El de verdad (Android; en iPhone llegará con su extensión de WidgetKit).
class HomeTonightWidget implements TonightWidget {
  const HomeTonightWidget();

  static const _android = 'TonightWidgetProvider';

  /// Lo último que se mandó, para no redibujar si no cambió.
  static String? _last;

  @override
  Future<void> show({
    required String storyKey,
    required String title,
    required String subtitle,
    required Widget cover,
  }) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    final stamp = '$storyKey|$title|$subtitle';
    if (_last == stamp) return;
    try {
      await HomeWidget.renderFlutterWidget(
        SizedBox(
          width: 220,
          height: 220,
          child: ClipRRect(
              borderRadius: BorderRadius.circular(28), child: cover),
        ),
        key: 'tonight_cover',
        logicalSize: const Size(220, 220),
        pixelRatio: 1.5,
      );
      await HomeWidget.saveWidgetData<String>('tonight_story', storyKey);
      await HomeWidget.saveWidgetData<String>('tonight_title', title);
      await HomeWidget.saveWidgetData<String>('tonight_sub', subtitle);
      await HomeWidget.updateWidget(androidName: _android);
      _last = stamp;
    } catch (e) {
      debugPrint('No se pudo poner al día el widget: $e');
    }
  }

  @override
  Future<String?> launchedWith() async {
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      return storyFrom(await HomeWidget.initiallyLaunchedFromHomeWidget());
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<String?> get taps => defaultTargetPlatform == TargetPlatform.android
      ? HomeWidget.widgetClicked.map(storyFrom)
      : const Stream.empty();
}

/// El cuento (`paquete:premisa`) de un enlace del widget (`mininoches://tonight?story=…`); null si no trae ninguno.
String? storyFrom(Uri? uri) {
  if (uri == null || uri.host != 'tonight') return null;
  final s = uri.queryParameters['story'];
  return s == null || s.isEmpty ? null : s;
}
