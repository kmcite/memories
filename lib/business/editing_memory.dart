import 'package:memories/domain/repositories/memories_repository.dart';
import 'package:memories/apis/image_picker.g.dart';
import 'package:memories/domain/models/memory.dart';
import 'package:memories/services/image_picker.dart';
import 'package:memories/utils/provider.dart';
import 'package:memories/utils/reactive.dart';
import 'package:memories/utils/files.dart';

final editingMemoryProvider = provider(
  (f) => EditingMemory(
    memoriesRepositoryProvider(f),
    imagePickerProvider(f),
  ),
);

class EditingMemory {
  EditingMemory(this.memoriesRepository, this.imagePicker);

  final MemoriesRepository memoriesRepository;
  final ImagePicker imagePicker;
  final title = signal('');
  final description = signal('');
  final mood = signal('');
  final tags = signal(<String>[]);
  final id = signal(0);
  final location = signal('');
  final isPrivate = signal(false);
  final isPinned = signal(false);
  final selectedTags = signal(<MemoryTag>[]);
  final mediaList = signal(<MemoryMedia>[]);

  Memory? _editing;
  Set<int> _originalMediaIds = {};

  /// Loads [memory] into the editable signals. Call before showing the edit
  /// screen.
  void load(Memory memory) {
    _editing = memory;
    _originalMediaIds = {for (final media in memory.media) media.id};
    id.set(memory.id);
    title.set(memory.title);
    description.set(memory.description);
    mood.set(memory.mood);
    location.set(memory.location);
    isPrivate.set(memory.isPrivate);
    isPinned.set(memory.isPinned);
    selectedTags.set(List.of(memory.tags));
    mediaList.set(List.of(memory.media));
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

  /// Persists the edited memory. Media removed during editing is deleted
  /// (media is owned by its memory; tags are shared, so only relations are
  /// updated).
  Future<void> save() async {
    final memory = _editing;
    if (memory == null) return;
    memory.title = title().trim();
    memory.description = description().trim();
    memory.mood = mood();
    memory.location = location().trim();
    memory.isPrivate = isPrivate();
    memory.isPinned = isPinned();
    memory.tags
      ..clear()
      ..addAll(selectedTags());
    memory.media
      ..clear()
      ..addAll(mediaList());
    await memoriesRepository.put(memory);

    final keptIds = {for (final media in mediaList()) media.id};
    final removedIds = _originalMediaIds.difference(keptIds);
    if (removedIds.isNotEmpty) {
      await memoriesRepository.deleteMedia(removedIds);
    }
    _editing = null;
    _originalMediaIds = {};
  }
}
