import 'package:caldero_engine/caldero_engine.dart';
import 'package:flutter/material.dart';

import '../catalog/catalog_widgets.dart';
import '../catalog/story_catalog.dart';
import '../ui/moral_style.dart';
import '../ui/palette.dart';

/// Una fila del inicio por enseñanza: su nombre y su frase, «Contar uno» (elige la app, siempre de esa enseñanza) y
/// las portadas de **todos** sus cuentos, primero los que pueden leer. Los de la suscripción llevan candado y abren
/// su ficha, con la vista previa gratis.
class MoralShelf extends StatelessWidget {
  const MoralShelf({
    super.key,
    required this.moralId,
    required this.name,
    required this.stories,
    required this.previews,
    required this.artFor,
    required this.isLocked,
    required this.onOpen,
    required this.onTell,
    required this.onSeeAll,
  });

  final String moralId;
  final String name;

  /// Ya ordenados (los que pueden leer, primero).
  final List<CatalogStory> stories;
  final CatalogPreviews previews;
  final ArtFor artFor;
  final bool Function(CatalogStory story) isLocked;
  final void Function(CatalogStory story) onOpen;

  /// «Contar uno»: la app elige uno de esta enseñanza.
  final VoidCallback onTell;

  /// La lista completa de esta enseñanza.
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final style = MoralStyle.of(moralId);
    return Column(
      key: Key('moral-shelf-$moralId'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: style.color.withValues(alpha: 0.22),
                shape: BoxShape.circle,
              ),
              child: Icon(style.icon, color: style.color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                key: Key('moral-see-all-$moralId'),
                onTap: onSeeAll,
                borderRadius: BorderRadius.circular(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: text.titleMedium!
                            .copyWith(fontWeight: FontWeight.w800)),
                    Text(style.blurb,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium!
                            .copyWith(color: Palette.mutedText)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: FilledButton.tonalIcon(
                key: Key('tell-moral-$moralId'),
                onPressed: onTell,
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                icon: const Icon(Icons.play_arrow_rounded, size: 20),
                label: const FittedBox(
                    fit: BoxFit.scaleDown, child: Text('Contar uno')),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 196,
          child: ListView.separated(
            key: Key('moral-row-$moralId'),
            scrollDirection: Axis.horizontal,
            itemCount: stories.length + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              if (i == stories.length) {
                return _SeeAllTile(onTap: onSeeAll);
              }
              final s = stories[i];
              return StoryTile(
                story: s,
                preview: previews.of(s),
                artFor: artFor,
                locked: isLocked(s),
                onTap: () => onOpen(s),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Portada pequeña con el título debajo (filas del inicio).
class StoryTile extends StatelessWidget {
  const StoryTile({
    super.key,
    required this.story,
    required this.preview,
    required this.artFor,
    required this.onTap,
    this.locked = false,
  });

  final CatalogStory story;
  final Story? preview;
  final ArtFor artFor;
  final VoidCallback onTap;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      width: 150,
      child: InkWell(
        key: Key('story-tile-${story.key}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                width: 150,
                height: 130,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    StoryCover(story: story, preview: preview, artFor: artFor),
                    if (story.isNew)
                      const Positioned(top: 8, right: 8, child: NewBadge()),
                    if (locked)
                      const Positioned(
                          left: 8, bottom: 8, child: LockBadge(size: 26)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(story.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.titleSmall!
                    .copyWith(fontWeight: FontWeight.w800, height: 1.2)),
          ],
        ),
      ),
    );
  }
}

class _SeeAllTile extends StatelessWidget {
  const _SeeAllTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 110,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 56),
          child: Material(
            color: Palette.card,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(18),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.grid_view_rounded,
                        color: Palette.mutedText),
                    const SizedBox(height: 6),
                    Text('Ver todos',
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge!
                            .copyWith(color: Palette.mutedText)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
