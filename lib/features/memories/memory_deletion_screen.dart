import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:memories/business/app_router.dart';
import 'package:memories/domain/models/memory.dart';
import 'package:memories/features/widgets.dart';
import 'package:memories/utils/di.dart';
/// Pushed as a page route but presented as a modal: translucent scrim +
/// dialog card. Tapping the scrim cancels.
class MemoryDeletionScreen extends AppScreen {
  const MemoryDeletionScreen(this.memory, {super.key});

  final Memory memory;

  @override
  Widget build(BuildContext context) {
    final memories = context.memories;
    final scheme = Theme.of(context).colorScheme;

    return GlassScaffold(
      backgroundColor: scheme.scrim.withValues(alpha: 0.45),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: context.router.pop,
        child: Center(
          child: GestureDetector(
            onTap: () {}, // swallow taps on the card itself
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: AppCard(
                elevated: true,
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.delete_outline_rounded, color: scheme.error),
                        const SizedBox(width: 8),
                        Text(
                          'Delete Memory?',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '"${memory.title.isEmpty ? 'Untitled' : memory.title}" and its media will be permanently deleted. This action cannot be undone.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: GlassButton.custom(
                            onTap: context.router.pop,
                            style: GlassButtonStyle.filled,
                            surfaceStyle: GlassSurfaceStyle.solid,
                            shape: const LiquidRoundedRectangle(
                              borderRadius: 16,
                            ),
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
                        const SizedBox(width: 12),
                        Expanded(
                          child: GlassButton.custom(
                            onTap: () {
                              memories.delete(memory.id);
                              context.router.pop();
                            },
                            style: GlassButtonStyle.prominent,
                            surfaceStyle: GlassSurfaceStyle.solid,
                            tintColor: scheme.error,
                            shape: const LiquidRoundedRectangle(
                              borderRadius: 16,
                            ),
                            child: const Center(
                              child: Text(
                                'Delete',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
