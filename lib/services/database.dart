import 'dart:async';
import 'dart:convert';

import 'package:memories/apis/database.g.dart';
import 'package:memories/domain/models/memory.dart';
import 'package:memories/utils/provider.dart';

enum MemoriesCollection { memories, media, tags }

/// In-memory cache, change streams, and serialized writes over [DatabaseApi].
class MemoriesDatabase {
  MemoriesDatabase({DatabaseApi? api}) : _api = api ?? DatabaseApi();

  final DatabaseApi _api;

  /// Native document store used by repositories for direct collection access.
  DatabaseApi get api => _api;

  Future<void>? _openFuture;
  var _open = false;
  Future<void> _writeChain = Future<void>.value();

  List<Memory> memories = [];
  List<MemoryMedia> media = [];
  List<MemoryTag> tags = [];

  final memoriesChanges = StreamController<List<Memory>>.broadcast();
  final mediaChanges = StreamController<List<MemoryMedia>>.broadcast();
  final tagsChanges = StreamController<List<MemoryTag>>.broadcast();

  Future<void> open() async {
    if (_open) return;
    _openFuture ??= _initialize();
    try {
      await _openFuture;
      _open = true;
    } catch (_) {
      _openFuture = null;
      rethrow;
    }
  }

  Future<void> _initialize() async {
    await _api.open();
    final results = await Future.wait([
      _api.getAll(MemoriesCollection.media.name),
      _api.getAll(MemoriesCollection.tags.name),
      _api.getAll(MemoriesCollection.memories.name),
    ]);
    media = decode(results[0], MemoryMedia.fromJson);
    tags = decode(results[1], MemoryTag.fromJson);
    attachMemories(decode(results[2], Memory.fromJson));
    emitMedia();
    emitTags();
    emitMemories();
  }

  Future<T> enqueueWrite<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _writeChain = _writeChain.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<void> ensureOpen() => open();

  int nextId(Iterable<int> ids) =>
      ids.isEmpty ? 1 : ids.reduce((a, b) => a > b ? a : b) + 1;

  Map<String, dynamic> documentJson(DatabaseDocument document) {
    final decoded = jsonDecode(document.dataJson);
    final json = decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : <String, dynamic>{};
    final id = int.tryParse(document.id);
    if (id != null) json['id'] = id;
    return json;
  }

  String encode(Map<String, dynamic> json) {
    final payload = Map<String, dynamic>.from(json)..remove('id');
    return jsonEncode(payload);
  }

  DatabaseDocument document(int id, Map<String, dynamic> json) =>
      DatabaseDocument(id: '$id', dataJson: encode(json));

  List<T> decode<T>(
    List<DatabaseDocument> documents,
    T Function(Map<String, dynamic> json) fromJson,
  ) => documents.map((document) => fromJson(documentJson(document))).toList();

  void attachMemories(List<Memory> loaded) {
    final mediaById = {for (final item in media) item.id: item};
    final tagsById = {for (final item in tags) item.id: item};
    memories = loaded.map((memory) {
      memory.attachFromStores(mediaById: mediaById, tagsById: tagsById);
      return memory;
    }).toList();
  }

  void emitMemories() => memoriesChanges.add(List.unmodifiable(memories));

  void emitMedia() => mediaChanges.add(List.unmodifiable(media));

  void emitTags() => tagsChanges.add(List.unmodifiable(tags));

  Future<void> reloadMedia() async {
    media = decode(
      await _api.getAll(MemoriesCollection.media.name),
      MemoryMedia.fromJson,
    );
    emitMedia();
  }

  Future<void> reloadTags() async {
    tags = decode(
      await _api.getAll(MemoriesCollection.tags.name),
      MemoryTag.fromJson,
    );
    emitTags();
  }

  Future<void> reloadMemories() async {
    attachMemories(
      decode(
        await _api.getAll(MemoriesCollection.memories.name),
        Memory.fromJson,
      ),
    );
    emitMemories();
  }
}

final appDatabaseProvider = provider<MemoriesDatabase>(
  (f) => MemoriesDatabase()..open(),
);