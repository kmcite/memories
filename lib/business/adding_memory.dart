import 'package:flutter/widgets.dart';
import 'package:memories/domain/repositories/memories_repository.dart';
import 'package:memories/apis/image_picker.g.dart';
import 'package:memories/domain/models/memory.dart';
import 'package:memories/services/image_picker.dart';
import 'package:memories/utils/provider.dart';
import 'package:memories/utils/reactive.dart';
import 'package:memories/utils/files.dart';

import 'app_router.dart';

final addingMemoryProvider = provider(
  (f) => AddingMemory(
    memoriesRepositoryProvider(f),
    routerProvider(f),
    imagePickerProvider(f),
  ),
);

class AddingMemory {
  AddingMemory(this.memoriesRepository, this.router, this.imagePicker);

  final MemoriesRepository memoriesRepository;
  final MemoriesRouter router;
  final ImagePicker imagePicker;
  final title = signal('');
  final mood = signal('😊');
  final description = signal('');
  final location = signal('');
  final isPrivate = signal(false);
  final isPinned = signal(false);
  final selectedTags = signal(<MemoryTag>[]);
  final mediaList = signal(<MemoryMedia>[]);

  void resetAddingMemory() {
    title.set('');
    mood.set('😊');
    description.set('');
    location.set('');
    isPrivate.set(false);
    isPinned.set(false);
    selectedTags.set([]);
    mediaList.set([]);
  }

  /// Picks images from the gallery and copies them into the app documents
  /// directory so they survive cache cleanup.
  Future<void> pickMedia() async {
    final picked = await imagePicker.pickImages(
      source: ImageSource.gallery,
      allowMultiple: true,
    );
    if (picked.isEmpty) return;
    final imported = <MemoryMedia>[
      for (final file in picked)
        MemoryMedia(path: await importMediaBytes(file.name, file.bytes)),
    ];
    mediaList.set([...mediaList(), ...imported]);
  }

  void removeMedia(MemoryMedia media) {
    mediaList.set(mediaList().where((m) => !identical(m, media)).toList());
  }

  late final addMemory = computed<VoidCallback>(() {
    return () async {
      final memory = Memory(
        title: title().trim(),
        mood: mood(),
        description: description().trim(),
        location: location().trim(),
        isPrivate: isPrivate(),
        isPinned: isPinned(),
      );

      memory.tags.addAll(selectedTags());
      memory.media.addAll(mediaList());

      await memoriesRepository.put(memory);
      resetAddingMemory();
    };
  });
}
