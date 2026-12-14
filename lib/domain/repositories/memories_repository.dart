import 'package:memories/services/database.dart';
import 'package:memories/domain/repositories/media_repository.dart';
import 'package:memories/domain/models/memory.dart';
import 'package:memories/utils/provider.dart';

final memoriesRepositoryProvider = provider(
  (f) => MemoriesRepository(
    appDatabaseProvider(f),
    mediasRepositoryProvider(f),
  ),
);

class MemoriesRepository {
  MemoriesRepository(this._db, this._mediaRepository);

  final MemoriesDatabase _db;
  final MediaRepository _mediaRepository;

  List<Memory> getAll() => List<Memory>.from(_db.memories);

  Memory? get(int id) {
    for (final item in _db.memories) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<int> put(Memory memory) => _db.enqueueWrite(() async {
    await _db.ensureOpen();

    var nextMediaId = _db.nextId(_db.media.map((m) => m.id));
    for (final item in memory.media) {
      if (item.id == 0) item.id = nextMediaId++;
    }

    var nextTagId = _db.nextId(_db.tags.map((t) => t.id));
    final newTags = <MemoryTag>[];
    for (final tag in memory.tags) {
      if (tag.id == 0) {
        tag.id = nextTagId++;
        newTags.add(tag);
      }
    }

    if (memory.id == 0) {
      memory.id = _db.nextId(_db.memories.map((m) => m.id));
    }

    if (memory.media.isNotEmpty) {
      await _db.api.putMany(
        collection: MemoriesCollection.media.name,
        documents: memory.media
            .map((item) => _db.document(item.id, item.toJson()))
            .toList(),
      );
    }
    if (newTags.isNotEmpty) {
      await _db.api.putMany(
        collection: MemoriesCollection.tags.name,
        documents: newTags
            .map((tag) => _db.document(tag.id, tag.toJson()))
            .toList(),
      );
    }
    await _db.api.put(
      collection: MemoriesCollection.memories.name,
      id: '${memory.id}',
      dataJson: _db.encode(memory.toJson()),
    );

    await _db.reloadMedia();
    await _db.reloadTags();
    await _db.reloadMemories();
    return memory.id;
  });

  Future<void> remove(int id) => _db.enqueueWrite(() async {
    await _db.ensureOpen();
    final memory = _db.memories.where((m) => m.id == id).firstOrNull;
    if (memory == null) return;
    final mediaIds = memory.media.map((m) => '${m.id}').toList();
    if (mediaIds.isNotEmpty) {
      await _db.api.removeMany(
        MemoriesCollection.media.name,
        mediaIds,
      );
      await _db.reloadMedia();
    }
    await _db.api.remove(
      MemoriesCollection.memories.name,
      '$id',
    );
    await _db.reloadMemories();
  });

  Future<void> deleteMedia(Iterable<int> ids) =>
      _mediaRepository.deleteMany(ids);

  Stream<List<Memory>> watch() async* {
    await _db.open();
    yield getAll();
    yield* _db.memoriesChanges.stream.map((list) => List<Memory>.from(list));
  }
}
