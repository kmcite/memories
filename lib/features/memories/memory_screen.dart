import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:memories/business/app_router.dart';
import 'package:memories/business/memory_detail.dart';
import 'package:memories/domain/models/memory.dart';
import 'package:memories/features/memories/edit_memory_screen.dart';
import 'package:memories/features/memories/memory_deletion_screen.dart';
import 'package:memories/utils/di.dart';
import 'package:memories/features/photo_viewer.dart';
import 'package:memories/features/widgets.dart';

class MemoryScreen extends AppScreen {
  final Memory memory;

  const MemoryScreen({required this.memory, super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final memoryDetail = memoryDetailProvider(context);
    memoryDetail.memory.value = memory;
    final current = memoryDetail.memory() ?? memory;
    final isFullscreen = memoryDetail.fullscreen();
    final media = current.media;
    final hasImages = media.any((m) => m.type == 'image' && m.path.isNotEmpty);

    return GlassScaffold(
      appBar: isFullscreen
          ? null
          : GlassAppBar(
              title: Text(current.title),
              actions: [
                GlassIconButton(
                  icon: const Icon(Icons.edit_outlined),
                  semanticLabel: 'Edit Memory',
                  onPressed: () {
                    context.editMemoryBloc.load(current);
                    context.router.push(const EditMemoryScreen());
                  },
                ),
                GlassIconButton(
                  icon: const Icon(Icons.delete_outline),
                  semanticLabel: 'Delete Memory',
                  onPressed: () {
                    context.router.push(MemoryDeletionScreen(current));
                  },
                ),
              ],
            ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (!hasImages)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: AppCard(
                  elevated: true,
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.photo_library_outlined,
                        size: 48,
                        color: colorScheme.outline.withOpacity(0.7),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No images or media here in this memory',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      GlassButton.custom(
                        onTap: memoryDetail.pickImage,
                        style: GlassButtonStyle.filled,
                        surfaceStyle: GlassSurfaceStyle.solid,
                        shape: const LiquidRoundedRectangle(borderRadius: 12),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.add_photo_alternate_rounded, size: 18),
                            SizedBox(width: 8),
                            Text('Add Image'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            MemoryPhotoGallery(media: media),
          Positioned(
            bottom: 24,
            right: 24,
            child: GlassIconButton(
              icon: Icon(
                isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
                size: 24,
              ),
              iconColor: colorScheme.primary,
              size: 48,
              semanticLabel: isFullscreen ? 'Exit Fullscreen' : 'Fullscreen',
              onPressed: memoryDetail.onFullscreenToggled,
            ),
          ),
        ],
      ),
    );
  }
}
