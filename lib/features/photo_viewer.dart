import 'dart:io' show File;
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:memories/domain/models/memory.dart';

String photoHeroTag(MemoryMedia media) {
  if (media.id != 0) return 'memory-media-${media.id}';
  return 'memory-media-draft-${Object.hash(media.path, media.type)}';
}

/// Full-screen photo viewer (pushed on the root navigator).
Future<void> openPhotoViewer(
  BuildContext context, {
  required List<MemoryMedia> items,
  required int initialIndex,
}) {
  if (items.isEmpty) return Future.value();
  final index = initialIndex.clamp(0, items.length - 1);
  return Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black.withOpacity(0.92),
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, __, ___) => PhotoViewerPage(
        items: items,
        initialIndex: index,
      ),
      transitionsBuilder: (_, animation, __, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    ),
  );
}

class PhotoHeroThumbnail extends StatelessWidget {
  const PhotoHeroThumbnail({
    required this.media,
    required this.child,
    super.key,
  });

  final MemoryMedia media;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Hero(tag: photoHeroTag(media), child: child);
  }
}

class PhotoViewerPage extends StatefulWidget {
  const PhotoViewerPage({
    required this.items,
    required this.initialIndex,
    super.key,
  });

  final List<MemoryMedia> items;
  final int initialIndex;

  @override
  State<PhotoViewerPage> createState() => _PhotoViewerPageState();
}

class _PhotoViewerPageState extends State<PhotoViewerPage> {
  static const _minScale = 0.5;
  static const _maxScale = 6.0;

  late int _index;

  final _transformController = TransformationController();
  double _rotationTurns = 0;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _transformController.addListener(_onTransformChanged);
  }

  @override
  void dispose() {
    _transformController.removeListener(_onTransformChanged);
    _transformController.dispose();
    super.dispose();
  }

  void _onTransformChanged() {
    if (mounted) setState(() {});
  }

  MemoryMedia get _current => widget.items[_index];

  void _resetView() {
    _transformController.value = Matrix4.identity();
    setState(() => _rotationTurns = 0);
  }

  void _stepPhoto(int delta) {
    final next = _index + delta;
    if (next < 0 || next >= widget.items.length) return;
    setState(() {
      _index = next;
      _resetView();
    });
  }

  void _zoomBy(double factor) {
    final matrix = _transformController.value.clone();
    final scale = matrix.getMaxScaleOnAxis();
    final target = (scale * factor).clamp(_minScale, _maxScale);
    if (target == scale) return;
    final adjustment = target / scale;
    matrix.scale(adjustment);
    _transformController.value = matrix;
  }

  void _rotateByQuarterTurn(int direction) {
    setState(() => _rotationTurns += direction);
    _transformController.value = Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    final media = _current;
    final theme = Theme.of(context);
    final item = _current;
    final initial = widget.items[widget.initialIndex];
    final showHero = photoHeroTag(item) == photoHeroTag(initial);

    return GlassScaffold(
      extendBody: false,
      backgroundColor: Colors.black87,
      appBar: GlassAppBar(
        backgroundColor: Colors.black54,
        leading: GlassIconButton(
          icon: const Icon(CupertinoIcons.xmark),
          iconColor: Colors.white,
          onPressed: () => Navigator.of(context).pop(),
          semanticLabel: 'Close',
        ),
        title: Text(
          widget.items.length > 1
              ? '${_index + 1} / ${widget.items.length}'
              : 'Photo',
          style: theme.textTheme.titleMedium?.copyWith(color: Colors.white),
        ),
        actions: [
          if (media.note != null && media.note!.isNotEmpty)
            GlassIconButton(
              icon: const Icon(CupertinoIcons.doc_text),
              iconColor: Colors.white,
              semanticLabel: 'Note',
              onPressed: () {
                GlassDialog.show<void>(
                  context: context,
                  title: 'Note',
                  message: media.note!,
                  actions: [
                    GlassDialogAction(
                      label: 'OK',
                      isPrimary: true,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: item.type != 'image' || item.path.isEmpty
                ? Icon(
                    Icons.broken_image_outlined,
                    size: 72,
                    color: Colors.white.withOpacity(0.5),
                  )
                : Transform.rotate(
                    angle: _rotationTurns * (math.pi / 2),
                    child: InteractiveViewer(
                      transformationController: _transformController,
                      minScale: _minScale,
                      maxScale: _maxScale,
                      child: showHero
                          ? Hero(
                              tag: photoHeroTag(item),
                              child: Image.file(
                                File(item.path),
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.broken_image_rounded,
                                  size: 72,
                                  color: Colors.white.withOpacity(0.5),
                                ),
                              ),
                            )
                          : Image.file(
                              File(item.path),
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.broken_image_rounded,
                                size: 72,
                                color: Colors.white.withOpacity(0.5),
                              ),
                            ),
                    ),
                  ),
          ),
          if (widget.items.length > 1) ...[
            Positioned(
              left: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: _GalleryArrow(
                  icon: CupertinoIcons.chevron_left,
                  enabled: _index > 0,
                  onPressed: () => _stepPhoto(-1),
                ),
              ),
            ),
            Positioned(
              right: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: _GalleryArrow(
                  icon: CupertinoIcons.chevron_right,
                  enabled: _index < widget.items.length - 1,
                  onPressed: () => _stepPhoto(1),
                ),
              ),
            ),
          ],
          Positioned(
            left: 16,
            right: 16,
            bottom: 16 + MediaQuery.paddingOf(context).bottom,
            child: GlassContainer(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              shape: const LiquidRoundedRectangle(borderRadius: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _ToolButton(
                    icon: CupertinoIcons.minus,
                    tooltip: 'Zoom out',
                    onPressed: () => _zoomBy(0.8),
                  ),
                  _ToolButton(
                    icon: CupertinoIcons.plus,
                    tooltip: 'Zoom in',
                    onPressed: () => _zoomBy(1.25),
                  ),
                  _ToolButton(
                    icon: CupertinoIcons.rotate_left,
                    tooltip: 'Rotate left',
                    onPressed: () => _rotateByQuarterTurn(-1),
                  ),
                  _ToolButton(
                    icon: CupertinoIcons.rotate_right,
                    tooltip: 'Rotate right',
                    onPressed: () => _rotateByQuarterTurn(1),
                  ),
                  _ToolButton(
                    icon: CupertinoIcons.arrow_2_squarepath,
                    tooltip: 'Reset zoom & rotation',
                    onPressed: _resetView,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GalleryArrow extends StatelessWidget {
  const _GalleryArrow({
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return GlassIconButton(
      icon: Icon(icon, size: 28),
      iconColor: Colors.white,
      size: 48,
      onPressed: enabled ? onPressed : null,
      semanticLabel: enabled ? 'Previous photo' : 'No previous photo',
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return GlassIconButton(
      icon: Icon(icon),
      iconColor: Colors.white,
      size: 40,
      onPressed: onPressed,
      semanticLabel: tooltip,
    );
  }
}

/// Swipeable gallery on the memory detail screen; tap opens [openPhotoViewer].
class MemoryPhotoGallery extends StatefulWidget {
  const MemoryPhotoGallery({required this.media, super.key});

  final List<MemoryMedia> media;

  @override
  State<MemoryPhotoGallery> createState() => _MemoryPhotoGalleryState();
}

class _MemoryPhotoGalleryState extends State<MemoryPhotoGallery> {
  late final PageController _controller;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
    _controller.addListener(() {
      final page = _controller.page?.round() ?? 0;
      if (page != _page && mounted) setState(() => _page = page);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<MemoryMedia> get _images => widget.media
      .where((m) => m.type == 'image' && m.path.isNotEmpty)
      .toList();

  @override
  Widget build(BuildContext context) {
    final images = _images;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (images.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: _controller,
            itemCount: images.length,
            itemBuilder: (context, index) {
              final item = images[index];
              return GestureDetector(
                onTap: () => openPhotoViewer(
                  context,
                  items: images,
                  initialIndex: index,
                ),
                child: PhotoHeroThumbnail(
                  media: item,
                  child: Image.file(
                    File(item.path),
                    fit: BoxFit.contain,
                    width: double.infinity,
                    errorBuilder: (_, __, ___) => Center(
                      child: Icon(
                        Icons.broken_image_rounded,
                        size: 64,
                        color: colorScheme.outline.withOpacity(0.5),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (images.length > 1) ...[
          const SizedBox(height: 12),
          Text(
            '${_page + 1} / ${images.length} · tap to zoom',
            style: theme.textTheme.labelLarge?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}
