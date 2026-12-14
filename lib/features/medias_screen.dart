import 'dart:io' show File;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:memories/business/app_router.dart';
import 'package:memories/domain/models/memory.dart';
import 'package:memories/utils/di.dart';
import 'package:memories/features/widgets.dart';
import 'package:memories/features/photo_viewer.dart';

class MediasScreen extends AppScreen {
  const MediasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final mediasAndTagsState = context.mediasAndTagsState;
    final mediaList = mediasAndTagsState.medias();
    final queueList = mediasAndTagsState.queue();
    final failuresCount = mediasAndTagsState.failures();

    return GlassScaffold(
      extendBody: false,
      appBar: GlassAppBar(
        leading: GlassIconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => Navigator.of(context).maybePop(),
          semanticLabel: 'Back',
        ),
        title: const Text('Media Library'),
        actions: [
          if (queueList.isNotEmpty)
            GlassBadge(
              count: queueList.length,
              child: const Padding(
                padding: EdgeInsets.all(10),
                child: Icon(CupertinoIcons.arrow_2_circlepath, size: 24),
              ),
            ),
        ],
      ),
      body: mediaList.isEmpty
          ? const EmptyStateView(
              icon: CupertinoIcons.photo_on_rectangle,
              title: 'No media found',
              message: 'Photos and videos you add to memories appear here.',
            )
          : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: mediaList.length,
              itemBuilder: (context, index) {
                final media = mediaList[index];
                final images = mediaList
                    .where((m) => m.type == 'image' && m.path.isNotEmpty)
                    .toList();
                return _MediaTile(media: media, gallery: images);
              },
            ),
      bodyOverlays: failuresCount > 0
          ? [
              Positioned(
                right: 16,
                bottom: 16 + MediaQuery.paddingOf(context).bottom,
                child: GlassButton.custom(
                  onTap: () {},
                  height: 48,
                  label: '$failuresCount Failures',
                  style: GlassButtonStyle.prominent,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        CupertinoIcons.exclamationmark_triangle,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text('$failuresCount Failures'),
                    ],
                  ),
                ),
              ),
            ]
          : null,
    );
  }
}

class _MediaTile extends StatelessWidget {
  final MemoryMedia media;
  final List<MemoryMedia> gallery;

  const _MediaTile({required this.media, required this.gallery});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: media.path,
      child: AppMediaTileFrame(
        onTap: () {
          if (media.type == 'image' && media.path.isNotEmpty) {
            final index = gallery.indexWhere((m) => m.id == media.id);
            openPhotoViewer(
              context,
              items: gallery,
              initialIndex: index < 0 ? 0 : index,
            );
          } else {
            _showMediaDetailDialog(context, media);
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            media.type == 'image'
                ? PhotoHeroThumbnail(
                    media: media,
                    child: Image.file(
                      File(media.path),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => ColoredBox(
                        color: scheme.surfaceContainerHighest,
                        child: const Icon(Icons.broken_image, size: 32),
                      ),
                    ),
                  )
                : ColoredBox(
                    color: scheme.surfaceContainerHighest,
                    child: Icon(
                      media.type == 'video'
                          ? CupertinoIcons.video_camera
                          : media.type == 'audio'
                          ? CupertinoIcons.music_note
                          : CupertinoIcons.doc,
                      size: 32,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
            if (media.note != null && media.note!.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  child: AppMediaCaptionBar(text: media.note!),
                ),
              ),
            Positioned(
              top: 6,
              right: 6,
              child: AppOverlayIconButton(
                icon: CupertinoIcons.trash,
                tooltip: 'Delete media',
                onPressed: () => _confirmDelete(context, media),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<bool> _confirmDelete(BuildContext context, MemoryMedia media) async {
  final confirmed = await GlassDialog.show<bool>(
    context: context,
    title: 'Delete Media?',
    message:
        'This media will be permanently deleted from your library and memories. This action cannot be undone.',
    actions: [
      GlassDialogAction(
        label: 'Cancel',
        onPressed: () => Navigator.pop(context, false),
      ),
      GlassDialogAction(
        label: 'Delete',
        isDestructive: true,
        onPressed: () => Navigator.pop(context, true),
      ),
    ],
  );

  if (confirmed == true && context.mounted) {
    await context.mediasAndTagsState.removeMedia(media);
    if (context.mounted) {
      GlassToast.show(
        context,
        message: 'Media removed successfully',
        type: GlassToastType.neutral,
        duration: const Duration(seconds: 2),
      );
    }
    return true;
  }
  return false;
}

void _showMediaDetailDialog(BuildContext context, MemoryMedia media) {
  final scheme = Theme.of(context).colorScheme;
  GlassDialog.show<void>(
    context: context,
    maxWidth: 500,
    title: media.type.toUpperCase(),
    content: ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 480),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 260,
            color: scheme.surfaceContainerHighest,
            alignment: Alignment.center,
            child: media.type == 'image'
                ? InteractiveViewer(
                    child: Image.file(
                      File(media.path),
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.broken_image, size: 64),
                      ),
                    ),
                  )
                : Icon(
                    media.type == 'video'
                        ? CupertinoIcons.video_camera
                        : media.type == 'audio'
                        ? CupertinoIcons.music_note
                        : CupertinoIcons.doc,
                    size: 64,
                  ),
          ),
          if (media.note != null && media.note!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Text(
                media.note!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Text(
              media.path,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: scheme.outline,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    ),
    actions: [
      GlassDialogAction(
        label: 'Delete',
        isDestructive: true,
        onPressed: () async {
          final deleted = await _confirmDelete(context, media);
          if (deleted && context.mounted) {
            Navigator.pop(context);
          }
        },
      ),
      GlassDialogAction(
        label: 'Close',
        isPrimary: true,
        onPressed: () => Navigator.pop(context),
      ),
    ],
  );
}
