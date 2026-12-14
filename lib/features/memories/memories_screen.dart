import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:memories/domain/models/memory.dart';
import 'package:memories/features/medias_screen.dart';
import 'package:memories/features/memories/add_memory_screen.dart';

import 'package:memories/features/memories/memory_tile.dart';
import 'package:memories/features/settings/settings_screen.dart';
import 'package:memories/features/tags_screen.dart';
import 'package:memories/utils/di.dart';
import 'package:memories/features/widgets.dart';
import 'package:memories/business/app_router.dart';

class MemoriesScreen extends AppScreen {
  const MemoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lockingMechanism = context.lockingMechanism;
    final searching = context.searching;

    // Watching signals for real-time reactive updates
    final filtered = searching.filteredMemories();
    final query = searching.search();

    return _MemoriesView(
      memories: filtered,
      query: query,
      onSearch: searching.onSearch,
      onClearSearch: () => searching.onSearch(''),
      onLock: lockingMechanism.lock,
    );
  }
}

/// Holds the [GlassLargeTitleController] (a [ChangeNotifier] that must be
/// disposed) while the reactive signal reads stay in [MemoriesScreen.build]
/// so the [Consumer] element keeps tracking them.
class _MemoriesView extends StatefulWidget {
  const _MemoriesView({
    required this.memories,
    required this.query,
    required this.onSearch,
    required this.onClearSearch,
    required this.onLock,
  });

  final List<Memory> memories;
  final String query;
  final ValueChanged<String> onSearch;
  final VoidCallback onClearSearch;
  final VoidCallback onLock;

  @override
  State<_MemoriesView> createState() => _MemoriesViewState();
}

class _MemoriesViewState extends State<_MemoriesView> {
  final _titleController = GlassLargeTitleController();

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.memories.length;
    final query = widget.query;

    return GlassScaffold(
      appBar: GlassAppBar(
        title: const Text('Memories'),
        largeTitleController: _titleController,
        actions: [
          GlassButtonGroup.icons(
            items: [
              GlassButtonGroupItem(
                icon: const Icon(Icons.photo_library_outlined),
                label: 'Media Library',
                onTap: () => context.router.push(const MediasScreen()),
              ),
              GlassButtonGroupItem(
                icon: const Icon(Icons.label_outlined),
                label: 'Tags',
                onTap: () => context.router.push(const TagsScreen()),
              ),
              GlassButtonGroupItem(
                icon: const Icon(Icons.settings_outlined),
                label: 'Settings',
                onTap: () => context.router.push(const SettingsScreen()),
              ),
              GlassButtonGroupItem(
                icon: Icon(
                  Icons.lock_outline_rounded,
                  color: Theme.of(context).colorScheme.error,
                ),
                label: 'Lock Application',
                onTap: widget.onLock,
              ),
            ],
          ),
        ],
      ),
      body: CustomScrollView(
        controller: _titleController.scrollController,
        slivers: [
          GlassLargeTitle(
            text: 'Memories',
            controller: _titleController,
            searchBar: AppSearchBar(
              hintText: 'Search memories...',
              text: query,
              onChanged: widget.onSearch,
              onClear: widget.onClearSearch,
            ),
          ),
          if (count == 0)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyStateView(
                icon: query.isEmpty
                    ? Icons.auto_stories_outlined
                    : Icons.search_off_rounded,
                title: query.isEmpty
                    ? 'No memories yet'
                    : 'No matching memories found',
                message: query.isEmpty
                    ? 'Tap below to capture your first memory.'
                    : 'Try a different word or tag.',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              sliver: SliverList.builder(
                itemCount: count,
                itemBuilder: (context, index) {
                  return MemoryTile(
                    memory: widget.memories[index],
                  );
                },
              ),
            ),
        ],
      ),
      bodyOverlays: [
        PositionedDirectional(
          bottom: 16 + MediaQuery.paddingOf(context).bottom,
          end: 16,
          child: GlassButton.custom(
            onTap: () => context.router.push(const AddMemoryScreen()),
            style: GlassButtonStyle.prominent,
            shape: const LiquidRoundedSuperellipse(borderRadius: 28),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, color: Colors.white),
                SizedBox(width: 8),
                Text(
                  'Add Memory',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
