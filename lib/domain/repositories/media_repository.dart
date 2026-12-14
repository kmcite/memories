import 'package:memories/services/database.dart';
import 'package:memories/domain/models/memory.dart';
import 'package:memories/utils/provider.dart';

final mediasRepositoryProvider = provider(
  (f) => MediaRepository(appDatabaseProvider(f)),
);

class MediaRepository {
  MediaRepository(this._db);

  final MemoriesDatabase _db;

  List<MemoryMedia> getAll() => List<MemoryMedia>.of(_db.media);

  MemoryMedia? get(int id) {
    for (final item in _db.media) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<int> put(MemoryMedia media) => _db.enqueueWrite(() async {
    await _db.ensureOpen();
    if (media.id == 0) {
      media.id = _db.nextId(_db.media.map((m) => m.id));
    }
    await _db.api.put(
      collection: MemoriesCollection.media.name,
      id: '${media.id}',
      dataJson: _db.encode(media.toJson()),
    );
    await _db.reloadMedia();
    await _db.reloadMemories();
    return media.id;
  });

  Future<void> delete(int id) => deleteMany([id]);

  Future<void> deleteMany(Iterable<int> ids) => _db.enqueueWrite(() async {
    final values = ids.map((id) => '$id').toList();
    if (values.isEmpty) return;
    await _db.ensureOpen();
    await _db.api.removeMany(
      MemoriesCollection.media.name,
      values,
    );
    await _db.reloadMedia();
    await _db.reloadMemories();
  });

  Stream<List<MemoryMedia>> watch() async* {
    await _db.open();
    yield getAll();
    yield* _db.mediaChanges.stream.map((list) => List<MemoryMedia>.from(list));
  }
}
