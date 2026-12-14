import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:memories/domain/repositories/local_profile_repository.dart';
import 'package:memories/domain/models/local_profile.dart';
import 'package:memories/features/memories/memories_screen.dart';
import 'package:memories/features/startup/locked_screen.dart';
import 'package:memories/features/startup/setup_screen.dart';
import 'package:memories/services/biometric_lock.dart';
import 'package:memories/services/preferences.dart';
import 'package:memories/utils/provider.dart';
import 'package:memories/utils/reactive.dart';

import 'app_router.dart';

final lockingMechanismProvider = provider(
  (f) => LockingMechanism(
    routerProvider(f),
    localProfileRepositoryProvider(f),
    preferencesProvider(f),
    biometricLockProvider(f),
  )..init(),
);

class LockingMechanism {
  LockingMechanism(
    this.router,
    this.localProfileRepository,
    this.preferences,
    this.biometricLock,
  ) {
    effect(() {
      if (!profileReady()) return;
      final AppScreen target = switch ((profile(), locked())) {
        (null, _) => const SetupScreen(),
        (_, true) => const LockedScreen(),
        _ => const MemoriesScreen(),
      };
      untracked(() {
        if (router.current.runtimeType != target.runtimeType ||
            router.canPop()) {
          router.clearAndGo(target);
        }
      });
    });
  }

  final MemoriesRouter router;
  final LocalProfileRepository localProfileRepository;
  final Preferences preferences;
  final BiometricLock biometricLock;

  final profile = signal<LocalProfile?>(null, name: 'profile');
  final profileReady = signal(false);
  final locked = signal(true, name: 'locking');
  final typedPassword = signal('');
  final biometricUnlockEnabled = signal(false);
  final biometricUnlockBusy = signal(false);
  final autoLockOnBackground = signal(true);
  late final isUnlockAllowed = computed(() => _verify(typedPassword()));
  late final biometricDeviceReady = computed(() {
    final status = biometricLock.status();
    return status.isSupported && status.isEnrolled;
  });

  bool get canOfferBiometricUnlock =>
      biometricUnlockEnabled() && biometricDeviceReady.value;

  static String _hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  static String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  bool _verify(String password) {
    final current = profile();
    if (current == null || password.isEmpty) return false;
    return _hash(password, current.salt) == current.passwordHash;
  }

  void init() {
    localProfileRepository.ensureLoaded().then((stored) {
      profile.set(stored);
      locked.set(stored != null);
      profileReady.set(true);
    });
    preferences
        .getBool(PreferenceKeys.biometricUnlock)
        .then(biometricUnlockEnabled.set);
    preferences
        .getBool(PreferenceKeys.autoLockOnBackground, defaultValue: true)
        .then(autoLockOnBackground.set);
    biometricLock.refreshStatus();
  }

  Future<void> setAutoLockOnBackground(bool enabled) async {
    await preferences.setBool(PreferenceKeys.autoLockOnBackground, enabled);
    autoLockOnBackground.set(enabled);
  }

  /// Called when the OS moves the app to the background (paused / hidden).
  void onAppBackgrounded() {
    if (!profileReady() || profile() == null) return;
    if (!autoLockOnBackground()) return;
    if (locked()) return;
    lock();
  }

  Future<bool> setBiometricUnlock(bool enabled) async {
    if (enabled) {
      await biometricLock.refreshStatus();
      if (!biometricDeviceReady.value) return false;
      final verified = await biometricLock.authenticate(
        reason: 'Confirm to turn on biometric unlock',
      );
      if (!verified) return false;
    }
    await preferences.setBool(PreferenceKeys.biometricUnlock, enabled);
    biometricUnlockEnabled.set(enabled);
    return true;
  }

  /// UI entry point: keeps [biometricUnlockBusy] in sync for the settings switch.
  Future<bool> toggleBiometricUnlock(bool enabled) async {
    if (biometricUnlockBusy()) return false;
    biometricUnlockBusy.set(true);
    try {
      return await setBiometricUnlock(enabled);
    } finally {
      biometricUnlockBusy.set(false);
    }
  }

  Future<bool> unlockWithBiometric() async {
    if (!canOfferBiometricUnlock) return false;
    final verified = await biometricLock.authenticate(
      reason: 'Confirm it is you to open Memories',
    );
    if (verified) {
      typedPassword.set('');
      locked.set(false);
    }
    return verified;
  }

  Future<void> completeSetup({
    required String username,
    required String password,
    bool enableBiometricUnlock = false,
  }) async {
    final salt = _generateSalt();
    final local = LocalProfile(
      username: username,
      salt: salt,
      passwordHash: _hash(password, salt),
    );
    await localProfileRepository.save(local);
    profile.set(local);
    typedPassword.set('');
    locked.set(false);
    if (enableBiometricUnlock && biometricDeviceReady.value) {
      await setBiometricUnlock(true);
    }
  }

  Future<void> clearProfileAndReturnToSetup() async {
    await localProfileRepository.clear();
    await setBiometricUnlock(false);
    profile.set(null);
    typedPassword.set('');
    locked.set(false);
  }

  void updateDisplayName(String username) {
    final current = profile();
    if (current == null) return;
    current.username = username;
    localProfileRepository.save(current);
    profile.set(
      LocalProfile(
        id: current.id,
        username: current.username,
        salt: current.salt,
        passwordHash: current.passwordHash,
      ),
    );
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (!_verify(currentPassword)) return false;
    final current = profile();
    if (current == null) return false;
    current.salt = _generateSalt();
    current.passwordHash = _hash(newPassword, current.salt);
    await localProfileRepository.save(current);
    profile.set(
      LocalProfile(
        id: current.id,
        username: current.username,
        salt: current.salt,
        passwordHash: current.passwordHash,
      ),
    );
    return true;
  }

  void lock() {
    typedPassword.set('');
    locked.set(true);
  }

  void unlock() {
    if (locked() && isUnlockAllowed.value) {
      typedPassword.set('');
      locked.set(false);
    }
  }
}
