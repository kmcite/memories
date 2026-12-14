import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:memories/business/app_router.dart';

import 'package:memories/domain/models/memory.dart';
import 'package:memories/utils/di.dart';
import 'package:memories/utils/reactive.dart';
import 'package:memories/utils/theme.dart';
import 'package:memories/features/widgets.dart';

class TagsScreen extends AppScreen {
  const TagsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      extendBody: false,
      appBar: GlassAppBar(
        leading: GlassIconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => Navigator.of(context).maybePop(),
          semanticLabel: 'Back',
        ),
        title: const Text('Tags & Topics'),
      ),
      body: const TagsList(),
      bodyOverlays: [
        Positioned(
          right: 16,
          bottom: 16 + MediaQuery.paddingOf(context).bottom,
          child: GlassButton.custom(
            onTap: () => _showAddTagDialog(context),
            height: 48,
            label: 'New Tag',
            style: GlassButtonStyle.prominent,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(CupertinoIcons.plus, size: 20),
                SizedBox(width: 8),
                Text('New Tag'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

void _showAddTagDialog(BuildContext context) {
  final controller = TextEditingController();
  GlassDialog.show<void>(
    context: context,
    title: 'Create Tag',
    content: GlassTextField(
      controller: controller,
      autofocus: true,
      placeholder: 'e.g. Travel, Family, Project',
      prefixIcon: const Icon(CupertinoIcons.tag, size: 20),
      onSubmitted: (_) {
        final value = controller.text.trim();
        if (value.isNotEmpty) {
          context.mediasAndTagsState.addTag(MemoryTag(value: value));
        }
        Navigator.pop(context);
      },
    ),
    actions: [
      GlassDialogAction(
        label: 'Cancel',
        onPressed: () => Navigator.pop(context),
      ),
      GlassDialogAction(
        label: 'Create',
        isPrimary: true,
        onPressed: () {
          final value = controller.text.trim();
          if (value.isNotEmpty) {
            context.mediasAndTagsState.addTag(MemoryTag(value: value));
          }
          Navigator.pop(context);
        },
      ),
    ],
  );
}

class TagsList extends Consumer {
  const TagsList({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.mediasAndTagsState;
    final tags = state.tags();

    if (tags.isEmpty) {
      return const EmptyStateView(
        icon: CupertinoIcons.tag,
        title: 'No tags yet',
        message: 'Create tags to organize and filter your memories quickly.',
      );
    }

    return ListView(
      padding: AppTheme.screenPadding,
      children: [
        Text(
          'Organize your memories with custom tags',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.outline,
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 10,
            runSpacing: 12,
            children: [
              for (final tag in tags)
                GlassChip(
                  label: tag.value,
                  enabled: true,
                  icon: const Icon(CupertinoIcons.tag, size: 16),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
