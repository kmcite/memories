import 'dart:async';
import 'dart:convert';

import 'package:memories/domain/models/local_profile.dart';
import 'package:memories/services/preferences.dart';
import 'package:memories/utils/provider.dart';

final localProfileRepositoryProvider = provider(
  (f) => LocalProfileRepository(preferencesProvider(f)),
);

/// On-device lock profile (display name + password hash), not app content data.
class LocalProfileRepository {
  LocalProfileRepository(this._preferences);

  final Preferences _preferences;

  LocalProfile? _cache;
  var _hydrated = false;
  final _changes = StreamController<LocalProfile?>.broadcast();

  bool get hasProfile => _cache != null;

  LocalProfile? get() => _cache;

  Future<LocalProfile?> ensureLoaded() async {
    if (_hydrated) return _cache;
    final raw = await _preferences.getString(PreferenceKeys.localProfile);
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _cache = LocalProfile.fromJson(decoded);
      }
    }
    _hydrated = true;
    _changes.add(_cache);
    return _cache;
  }

  Future<void> save(LocalProfile profile) async {
    profile.id = LocalProfile.localId;
    await _preferences.setString(
      PreferenceKeys.localProfile,
      jsonEncode(profile.toJson()),
    );
    _cache = profile;
    _hydrated = true;
    _changes.add(_cache);
  }

  Future<void> clear() async {
    await _preferences.remove(PreferenceKeys.localProfile);
    _cache = null;
    _hydrated = true;
    _changes.add(null);
  }

  Stream<LocalProfile?> watch() async* {
    await ensureLoaded();
    yield _cache;
    yield* _changes.stream;
  }
}