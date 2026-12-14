import 'package:memories/apis/biometric_lock.g.dart';
import 'package:memories/utils/provider.dart';
import 'package:memories/utils/reactive.dart';

final biometricLockProvider = provider((_) => BiometricLock());

class BiometricLock {
  BiometricLock({BiometricLockApi? api}) : _api = api ?? BiometricLockApi();

  final BiometricLockApi _api;

  final status = signal<BiometricLockStatus>(
    BiometricLockStatus(isSupported: false, isEnrolled: false),
  );

  bool get canUseDeviceLock => status().isSupported && status().isEnrolled;

  Future<void> refreshStatus() async {
    status.set(await _api.getStatus());
  }

  Future<bool> authenticate({String reason = 'Unlock Memories'}) =>
      _api.authenticate(reason);
}