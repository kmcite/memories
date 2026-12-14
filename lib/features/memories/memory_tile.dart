import 'dart:io';

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:memories/business/app_router.dart';
import 'package:memories/domain/models/memory.dart';
import 'package:memories/features/memories/memory_screen.dart';
import 'package:memories/features/photo_viewer.dart';
import 'package:memories/features/widgets.dart';
import 'package:memories/utils/theme.dart';

extension _RelativeTime on DateTime {
  String get relative {
    final d = DateTime.now().difference(this);
    if (d.inDays >= 1) return '${d.inDays}d';
    if (d.inHours >= 1) return '${d.inHours}h';
    if (d.inMinutes >= 1) return '${d.inMinutes}m';
    return 'now';
  }
}

class MemoryTile extends StatelessWidget {
  const MemoryTile({
    required this.memory,
    super.key,
  });

  final Memory memory;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = context.colorScheme;
    final meta = [
      if (memory.mood.isNotEmpty) memory.mood,
      memory.createdAt.relative,
    ].join(' · ');

    return AppListTileCard(
      onTap: () => context.router.push(
        MemoryScreen(memory: memory),
      ),
      child: GlassListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        titleStyle: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        subtitleStyle: theme.textTheme.bodyMedium?.copyWith(
          color: scheme.onSurface,
        ),
        leading: _Thumbnail(memory: memory),
        title: Text(
          memory.title.isEmpty ? 'Untitled' : memory.title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              meta,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (memory.description.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                memory.description,
                style: theme.textTheme.bodyMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if (memory.tags.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                memory.tags.map((t) => '#${t.value}').join(' '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
        trailing: memory.isPinned
            ? Icon(Icons.push_pin_rounded, size: 20, color: scheme.primary)
            : null,
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.memory});

  final Memory memory;

  @override
  Widget build(BuildContext context) {
    final imageMedia = memory.media
        .where((m) => m.type == 'image' && m.path.isNotEmpty)
        .firstOrNull;

    if (imageMedia != null) {
      return AppThumbnailFrame(
        child: PhotoHeroThumbnail(
          media: imageMedia,
          child: Image.file(
            File(imageMedia.path),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _placeholder(context),
          ),
        ),
      );
    }
    return _placeholder(context);
  }

  Widget _placeholder(BuildContext context) {
    final scheme = context.colorScheme;
    return AppThumbnailFrame(
      child: ColoredBox(
        color: scheme.surfaceContainerHighest,
        child: Icon(
          Icons.photo_library_outlined,
          size: 26,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
