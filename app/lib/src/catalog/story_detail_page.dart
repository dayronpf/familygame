import 'package:caldero_engine/caldero_engine.dart';
import 'package:flutter/material.dart';

import '../share.dart';
import '../shelf/story_shelf.dart';
import '../story_page.dart';
import '../ui/moral_style.dart';
import '../ui/palette.dart';
import '../ui/reading_text.dart';
import 'catalog_widgets.dart';
import 'story_catalog.dart';

/// Ficha de un cuento antes de abrirlo: la ilustración, su enseñanza, compartir y guardar, los botones
/// **Leer / Escuchar**, cuánto dura, cuántas escenas tiene, para qué edad es y cómo empieza.
class StoryDetailPage extends StatelessWidget {
  const StoryDetailPage({
    super.key,
    required this.story,
    required this.preview,
    required this.artFor,
    required this.shelf,
    required this.onStart,
    this.entry,
    this.locked = false,
    this.onUnlock,
    this.rating,
    this.familyVoice,
    this.onRecord,
    this.onListenFamily,
    this.onColoring,
  });

  /// Un dibujo del cuento para imprimir y colorear (`null` = no se ofrece).
  final VoidCallback? onColoring;

  /// Quién grabó este cuento con su voz («Papá»), si está grabado entero.
  final String? familyVoice;

  /// Grabar el cuento con la voz de la familia (`null` = no se ofrece).
  final VoidCallback? onRecord;

  /// Escuchar el cuento con la voz de la familia.
  final VoidCallback? onListenFamily;

  /// Nota media de los lectores (1–5), si el cuento ya tiene suficientes valoraciones.
  final double? rating;

  /// Cuento de la suscripción sin tenerla: se ve el principio y, en vez de Leer/Escuchar, «Desbloquear».
  final bool locked;
  final VoidCallback? onUnlock;

  final CatalogStory story;
  final Story? preview;
  final ArtFor artFor;
  final StoryShelf shelf;

  /// Abre el cuento en el modo elegido.
  final void Function(StoryStart start) onStart;

  /// Cómo queda en «Mis cuentos» (para el botón de guardar). `null` si no se pudo armar la vista previa.
  final ShelfEntry? entry;

  /// El principio del cuento, unas 3 líneas.
  String get _synopsis {
    final p = preview;
    if (p == null || p.scenes.isEmpty) return '';
    final first = p.scenes.first.text.trim();
    if (first.length <= 320) return first;
    final cut = first.lastIndexOf(' ', 300);
    return '${first.substring(0, cut < 0 ? 300 : cut)}…';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final style = MoralStyle.of(story.moral?.id ?? '');
    final e = entry;
    return Scaffold(
      backgroundColor: Palette.skyLow,
      body: ListenableBuilder(
        listenable: shelf,
        builder: (context, _) => CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 300,
              pinned: true,
              backgroundColor: Palette.skyTop,
              leading: IconButton(
                key: const Key('detail-back'),
                tooltip: 'Volver',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const CircleAvatar(
                  backgroundColor: Color(0x88000000),
                  child: Icon(Icons.arrow_back, color: Colors.white),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    StoryCover(story: story, preview: preview, artFor: artFor),
                    if (story.isNew)
                      const Positioned(
                          right: 16, bottom: 16, child: NewBadge()),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(style.icon, color: style.color, size: 20),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            [
                              if (story.moral != null) story.moral!.name,
                              story.info.name,
                            ].join(' · '),
                            style: text.bodyLarge!
                                .copyWith(color: Palette.mutedText),
                          ),
                        ),
                        IconButton(
                          key: const Key('detail-share'),
                          tooltip: 'Compartir',
                          onPressed: () => shareStory(context, story.title),
                          icon:
                              const Icon(Icons.ios_share, color: Palette.amber),
                        ),
                        if (e != null)
                          IconButton(
                            key: const Key('detail-favorite'),
                            tooltip: shelf.isFavorite(e)
                                ? 'Quitar de favoritos'
                                : 'Guardar en favoritos',
                            onPressed: () => shelf.toggleFavorite(e),
                            icon: Icon(
                              shelf.isFavorite(e)
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: const Color(0xFFFF7A9C),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(story.title,
                        style: text.headlineMedium!
                            .copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 18),
                    if (locked) ...[
                      SizedBox(
                        width: double.infinity,
                        height: 60,
                        child: FilledButton.icon(
                          key: const Key('detail-unlock'),
                          onPressed: onUnlock,
                          style: FilledButton.styleFrom(
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30)),
                            textStyle: text.titleLarge!
                                .copyWith(fontWeight: FontWeight.w800),
                          ),
                          icon: const Icon(Icons.lock_open),
                          label: const Text('Desbloquear todos los cuentos'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                          'Este cuento es de la suscripción. Puedes leer gratis cómo empieza.',
                          textAlign: TextAlign.center,
                          style: text.bodyMedium!
                              .copyWith(color: Palette.mutedText)),
                      if (preview != null && preview!.scenes.isNotEmpty)
                        Center(
                          child: TextButton.icon(
                            key: const Key('detail-preview'),
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => StoryPreviewPage(
                                  story: story,
                                  preview: preview!,
                                  artFor: artFor,
                                  onUnlock: onUnlock,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.menu_book),
                            label: const Text('Leer el principio gratis'),
                          ),
                        ),
                    ] else ...[
                      _ReadListenButtons(onStart: onStart),
                      if (familyVoice != null && onListenFamily != null) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton.tonalIcon(
                            key: const Key('detail-family-listen'),
                            onPressed: onListenFamily,
                            icon: const Icon(Icons.record_voice_over),
                            label: Text('Escuchar con la voz de $familyVoice'),
                          ),
                        ),
                      ],
                      if (onColoring != null)
                        Center(
                          child: TextButton.icon(
                            key: const Key('detail-coloring'),
                            onPressed: onColoring,
                            icon: const Icon(Icons.palette_outlined),
                            label: const Text('Dibujo para colorear'),
                          ),
                        ),
                      if (onRecord != null)
                        Center(
                          child: TextButton.icon(
                            key: const Key('detail-record'),
                            onPressed: onRecord,
                            icon: const Icon(Icons.mic_none),
                            label: Text(familyVoice == null
                                ? 'Grabar este cuento con mi voz'
                                : 'Grabarlo otra vez'),
                          ),
                        ),
                      const SizedBox(height: 10),
                      Center(
                        child: TextButton.icon(
                          key: const Key('detail-together'),
                          onPressed: () => onStart(StoryStart.together),
                          icon: const Icon(Icons.menu_book),
                          label: const Text('Leemos juntos (letra grande)'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    const Divider(color: Palette.cardSoft),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 18,
                      runSpacing: 8,
                      children: [
                        if (rating != null)
                          _Fact(Icons.star_rounded,
                              rating!.toStringAsFixed(1).replaceAll('.', ',')),
                        _Fact(Icons.schedule, '${story.minutes} min'),
                        _Fact(Icons.photo_library_outlined,
                            '${story.scenes} escenas'),
                        _Fact(Icons.child_care, story.agesLabel),
                        if (e != null && shelf.isFinished(e))
                          const _Fact(Icons.check_circle, 'Ya lo leyeron'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Divider(color: Palette.cardSoft),
                    const SizedBox(height: 12),
                    if (_synopsis.isNotEmpty)
                      Text(_synopsis,
                          key: const Key('detail-synopsis'),
                          style: text.bodyLarge!.copyWith(height: 1.45)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadListenButtons extends StatelessWidget {
  const _ReadListenButtons({required this.onStart});

  final void Function(StoryStart start) onStart;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget half(String label, IconData icon, StoryStart start, Key key,
            BorderRadius radius) =>
        Expanded(
          child: Material(
            color: Palette.amber,
            borderRadius: radius,
            child: InkWell(
              key: key,
              borderRadius: radius,
              onTap: () => onStart(start),
              child: SizedBox(
                height: 60,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  // Con letra muy grande se encoge en vez de salirse del botón.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, color: const Color(0xFF1B1233)),
                        const SizedBox(width: 8),
                        Text(label,
                            style: text.titleLarge!.copyWith(
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF1B1233))),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
    return Row(
      children: [
        half(
            'Leer',
            Icons.auto_stories,
            StoryStart.reader,
            const Key('detail-read'),
            const BorderRadius.horizontal(left: Radius.circular(30))),
        const SizedBox(width: 2),
        half(
            'Solo escuchar',
            Icons.nightlight_round,
            StoryStart.listen,
            const Key('detail-listen'),
            const BorderRadius.horizontal(right: Radius.circular(30))),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: Palette.mutedText),
          const SizedBox(width: 6),
          Text(label,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge!
                  .copyWith(color: Palette.cream, fontWeight: FontWeight.w700)),
        ],
      );
}

/// Vista previa de un cuento de la suscripción: la primera escena entera, con su dibujo, y al final la invitación a
/// desbloquearlo para seguir. Así la familia sabe qué compra antes de pagar.
class StoryPreviewPage extends StatelessWidget {
  const StoryPreviewPage({
    super.key,
    required this.story,
    required this.preview,
    required this.artFor,
    this.onUnlock,
  });

  final CatalogStory story;
  final Story preview;
  final ArtFor artFor;
  final VoidCallback? onUnlock;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: Palette.skyLow,
      appBar: AppBar(
        backgroundColor: Palette.skyTop,
        title: Text(story.title, overflow: TextOverflow.ellipsis),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          SizedBox(
            height: 220,
            child: StoryCover(story: story, preview: preview, artFor: artFor),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
            child: Text(
              context.readingText(preview.scenes.first.text.trim()),
              key: const Key('preview-text'),
              style: context
                  .readingStyle(text.titleMedium!.copyWith(height: 1.55)),
            ),
          ),
          const SizedBox(height: 22),
          Center(
            child: Text('¿Cómo sigue?',
                style: text.titleLarge!.copyWith(
                    color: Palette.amber, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 12),
          if (onUnlock != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: SizedBox(
                height: 56,
                child: FilledButton.icon(
                  key: const Key('preview-unlock'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    onUnlock!();
                  },
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28)),
                  ),
                  icon: const Icon(Icons.lock_open),
                  label: const Text('Desbloquear para seguir leyendo'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
