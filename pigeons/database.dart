import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/apis/database.g.dart',
    dartOptions: DartOptions(),
    kotlinOut:
        'android/app/src/main/kotlin/dev/loner/memories/database/DatabaseApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'dev.loner.memories.database'),
    cppHeaderOut: 'windows/runner/database_api.g.h',
    cppSourceOut: 'windows/runner/database_api.g.cpp',
    cppOptions: CppOptions(namespace: 'memories_database'),
    dartPackageName: 'memories',
  ),
)
class DatabaseDocument {
  DatabaseDocument({required this.id, required this.dataJson});

  String id;
  String dataJson;
}

@HostApi()
abstract class DatabaseApi {
  @async
  void open();

  @async
  DatabaseDocument? get(String collection, String id);

  @async
  List<DatabaseDocument> getAll(String collection);

  @async
  String put({
    required String collection,
    required String id,
    required String dataJson,
  });

  @async
  List<String> putMany({
    required String collection,
    required List<DatabaseDocument> documents,
  });

  @async
  void remove(String collection, String id);

  @async
  void removeMany(String collection, List<String> ids);

  @async
  void removeAll(String collection);
}