import 'package:memories/apis/preferences.g.dart';
import 'package:memories/utils/provider.dart';

final preferencesProvider = provider<Preferences>((f) => Preferences());

class Preferences {
  Preferences({PreferencesApi? api}) : _api = api ?? PreferencesApi();

  final PreferencesApi _api;

  Future<String?> getString(String key) => _api.get(key);

  Future<void> setString(String key, String value) => _api.set(key, value);

  Future<void> remove(String key) => _api.remove(key);

  Future<bool> containsKey(String key) => _api.containsKey(key);

  Future<bool> getBool(String key, {bool defaultValue = false}) async {
    final raw = await getString(key);
    if (raw == null) return defaultValue;
    return raw == 'true';
  }

  Future<void> setBool(String key, bool value) =>
      setString(key, value.toString());

  Future<int?> getInt(String key) async {
    final raw = await getString(key);
    if (raw == null) return null;
    return int.tryParse(raw);
  }

  Future<void> setInt(String key, int value) => setString(key, '$value');
}

abstract final class PreferenceKeys {
  static const darkMode = 'dark_mode';
  static const biometricUnlock = 'biometric_unlock';
  static const autoLockOnBackground = 'auto_lock_on_background';
  static const localProfile = 'local_profile';
}