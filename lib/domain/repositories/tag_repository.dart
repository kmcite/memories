import 'package:memories/services/database.dart';
import 'package:memories/domain/models/memory.dart';
import 'package:memories/utils/provider.dart';

final tagsRepositoryProvider = provider(
  (f) => TagRepository(appDatabaseProvider(f)),
);

class TagRepository {
  TagRepository(this._db);

  final MemoriesDatabase _db;

  List<MemoryTag> getAll() => List<MemoryTag>.of(_db.tags);

  MemoryTag? get(int id) {
    for (final item in _db.tags) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<int> put(MemoryTag tag) => _db.enqueueWrite(() async {
    await _db.ensureOpen();
    if (tag.id == 0) {
      tag.id = _db.nextId(_db.tags.map((t) => t.id));
    }
    await _db.api.put(
      collection: MemoriesCollection.tags.name,
      id: '${tag.id}',
      dataJson: _db.encode(tag.toJson()),
    );
    await _db.reloadTags();
    await _db.reloadMemories();
    return tag.id;
  });

  Future<void> delete(int id) => _db.enqueueWrite(() async {
    await _db.ensureOpen();
    await _db.api.remove(MemoriesCollection.tags.name, '$id');
    await _db.reloadTags();
    await _db.reloadMemories();
  });

  Stream<List<MemoryTag>> watch() async* {
    await _db.open();
    yield getAll();
    yield* _db.tagsChanges.stream.map((list) => List<MemoryTag>.from(list));
  }
}
