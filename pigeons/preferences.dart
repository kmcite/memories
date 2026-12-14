import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/apis/preferences.g.dart',
    dartOptions: DartOptions(),
    kotlinOut:
        'android/app/src/main/kotlin/dev/loner/memories/preferences/PreferencesApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'dev.loner.memories.preferences'),
    cppHeaderOut: 'windows/runner/preferences_api.g.h',
    cppSourceOut: 'windows/runner/preferences_api.g.cpp',
    cppOptions: CppOptions(namespace: 'memories_preferences'),
    dartPackageName: 'memories',
  ),
)
@HostApi()
abstract class PreferencesApi {
  @async
  String? get(String key);

  @async
  void set(String key, String value);

  @async
  void remove(String key);

  @async
  bool containsKey(String key);
}