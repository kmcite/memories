import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:memories/business/app_router.dart';
import 'package:memories/domain/models/memory.dart';
import 'package:memories/utils/di.dart';
import 'package:memories/features/photo_viewer.dart';
import 'package:memories/features/widgets.dart';

class EditMemoryScreen extends AppScreen {
  const EditMemoryScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bloc = context.editMemoryBloc;
    final mediaTags = context.mediasAndTagsState;

    final selectedMood = bloc.mood();
    final availableTags = mediaTags.tags();
    final isPrivate = bloc.isPrivate();
    final isPinned = bloc.isPinned();
    final selectedTags = bloc.selectedTags();
    final mediaList = bloc.mediaList();

    final moodOptions = ['😊', '😌', '🎉', '❤️', '🤔', '😢', '😡', '🚀'];

    return GlassScaffold(
      extendBody: false,
      appBar: GlassAppBar(
        title: const Text('Edit Memory'),
        actions: [
          GlassIconButton(
            icon: Icon(
              isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
            ),
            iconColor: isPinned ? scheme.primary : null,
            semanticLabel: 'Pin Memory',
            onPressed: () => bloc.isPinned.value = !isPinned,
          ),
          GlassIconButton(
            icon: Icon(
              isPrivate ? Icons.lock_rounded : Icons.lock_open_rounded,
            ),
            iconColor: isPrivate ? scheme.error : null,
            semanticLabel: 'Private Memory',
            onPressed: () => bloc.isPrivate.value = !isPrivate,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title Field
            AppTextField(
              initialValue: bloc.title(),
              onChanged: bloc.title.set,
              placeholder: 'Memory Title...',
              textStyle: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),

            // Mood Selector
            Text(
              'How are you feeling?',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 52,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: moodOptions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final mood = moodOptions[index];
                  final isSelected = mood == selectedMood;

                  return GlassToggle.button(
                    value: isSelected,
                    onChanged: (_) => bloc.mood.set(mood),
                    label: mood,
                    height: 52,
                    labelStyle: const TextStyle(fontSize: 22),
                    semanticsInMutuallyExclusiveGroup: true,
                  );
                },
              ),
            ),
            const SizedBox(height: 24),

            // Description Card
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              child: AppTextField(
                initialValue: bloc.description(),
                onChanged: bloc.description.set,
                maxLines: 5,
                placeholder: 'Write down what happened...',
              ),
            ),
            const SizedBox(height: 20),

            // Location Input
            Text(
              'Location',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            AppTextField(
              initialValue: bloc.location(),
              onChanged: bloc.location.set,
              placeholder: 'Where were you?',
              prefixIcon: const Icon(Icons.location_on_outlined),
            ),
            const SizedBox(height: 24),

            // Photos
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Photos',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                GlassButton.custom(
                  onTap: bloc.pickMedia,
                  shape: const LiquidRoundedRectangle(borderRadius: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add_photo_alternate_outlined, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        'Add',
                        style: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (mediaList.isEmpty)
              Text(
                'No photos attached',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.outline,
                ),
              )
            else
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: mediaList.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final media = mediaList[index];
                    return _EditableMediaThumb(
                      media: media,
                      gallery: mediaList,
                      onRemove: () => bloc.removeMedia(media),
                    );
                  },
                ),
              ),
            const SizedBox(height: 24),

            // Tags Section
            Text(
              'Tags',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in availableTags)
                  GlassToggle.button(
                    label: tag.value,
                    value: selectedTags.any((t) => t.id == tag.id),
                    onChanged: (selected) {
                      if (selected) {
                        bloc.selectedTags.value = [...selectedTags, tag];
                      } else {
                        bloc.selectedTags.value = selectedTags
                            .where((t) => t.id != tag.id)
                            .toList();
                      }
                    },
                  ),
              ],
            ),
            const SizedBox(height: 32),

            // Actions
            Row(
              children: [
                Expanded(
                  child: GlassButton.custom(
                    onTap: () => context.router.pop(),
                    style: GlassButtonStyle.filled,
                    shape: const LiquidRoundedRectangle(borderRadius: 16),
                    child: Center(
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: GlassButton.custom(
                    onTap: () async {
                      await bloc.save();
                      context.router.pop();
                    },
                    style: GlassButtonStyle.prominent,
                    shape: const LiquidRoundedRectangle(borderRadius: 16),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.check_rounded),
                          const SizedBox(width: 8),
                          const Text(
                            'Save Changes',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EditableMediaThumb extends StatelessWidget {
  final MemoryMedia media;
  final List<MemoryMedia> gallery;
  final VoidCallback onRemove;

  const _EditableMediaThumb({
    required this.media,
    required this.gallery,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final images =
        gallery.where((m) => m.type == 'image' && m.path.isNotEmpty).toList();
    final viewerIndex = images.indexWhere((m) => identical(m, media));

    return Stack(
      children: [
        GestureDetector(
          onTap: viewerIndex < 0
              ? null
              : () => openPhotoViewer(
                    context,
                    items: images,
                    initialIndex: viewerIndex,
                  ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: PhotoHeroThumbnail(
              media: media,
              child: Image.file(
                File(media.path),
                width: 96,
                height: 96,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 96,
                  height: 96,
                  color:
                      Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: const Icon(Icons.broken_image),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 2,
          right: 2,
          child: AppOverlayIconButton(
            icon: Icons.close_rounded,
            size: 26,
            tooltip: 'Remove',
            onPressed: onRemove,
          ),
        ),
      ],
    );
  }
}
