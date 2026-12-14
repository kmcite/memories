import 'dart:async';
import 'dart:io' show File;

import 'package:memories/domain/repositories/media_repository.dart';
import 'package:memories/domain/repositories/memories_repository.dart';
import 'package:memories/domain/repositories/tag_repository.dart';
import 'package:memories/domain/models/memory.dart';
import 'package:memories/utils/provider.dart';
import 'package:memories/utils/reactive.dart';

final mediasAndTagsProvider = provider(
  (f) => MediasAndTags(
    mediasRepositoryProvider(f),
    tagsRepositoryProvider(f),
    memoriesRepositoryProvider(f),
  ),
);

class MediasAndTags {
  final MediaRepository memoryMediasRepository;
  final TagRepository memoryTagsRepository;
  final MemoriesRepository memoriesRepository;

  final tags = listSignal(<MemoryTag>[]);
  final medias = listSignal(<MemoryMedia>[]);
  final queue = signal(<MemoryMedia>[]);
  final failures = signal(0);

  MediasAndTags(
    this.memoryMediasRepository,
    this.memoryTagsRepository,
    this.memoriesRepository,
  ) {
    [
      memoryMediasRepository.watch().listen(medias.set),
      memoryTagsRepository.watch().listen(tags.set),
    ];
  }

  Future<void> addTag(MemoryTag tag) async {
    final id = await memoryTagsRepository.put(tag);
    final storedTag = await memoryTagsRepository.get(id);
    if (storedTag != null && !tags().any((t) => t.id == storedTag.id)) {
      tags.set(List.of(tags())..add(storedTag));
    }
  }

  Future<void> removeTag(MemoryTag tag) async {
    await memoryTagsRepository.delete(tag.id);
    tags.set(tags().where((t) => t.id != tag.id).toList());
  }

  Future<void> addMemoryMedia(MemoryMedia memory) async {
    final id = await memoryMediasRepository.put(memory);
    final media = await memoryMediasRepository.get(id);
    if (media != null) {
      queueChanges(media);
    } else {
      failedToAddMedia();
    }
  }

  Future<void> removeMedia(MemoryMedia media) async {
    for (final memory in memoriesRepository.getAll()) {
      if (memory.media.any((m) => m.id == media.id)) {
        memory.media.removeWhere((m) => m.id == media.id);
        await memoriesRepository.put(memory);
      }
    }

    await memoryMediasRepository.delete(media.id);
    medias.set(medias().where((m) => m.id != media.id).toList());
    queue.set(queue().where((m) => m.id != media.id).toList());

    try {
      if (media.path.isNotEmpty) {
        final file = File(media.path);
        if (await file.exists()) {
          await file.delete();
        }
      }
    } catch (_) {}
  }

  void queueChanges(MemoryMedia media) {
    queue.set(List.of(queue())..add(media));
  }

  void failedToAddMedia() {
    failures.value++;
  }

  String get name => "MediasAndTagsState";
}
