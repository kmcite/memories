import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/apis/biometric_lock.g.dart',
    dartOptions: DartOptions(),
    kotlinOut:
        'android/app/src/main/kotlin/dev/loner/memories/biometric/BiometricLockApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'dev.loner.memories.biometric'),
    cppHeaderOut: 'windows/runner/biometric_lock_api.g.h',
    cppSourceOut: 'windows/runner/biometric_lock_api.g.cpp',
    cppOptions: CppOptions(namespace: 'memories_biometric'),
    dartPackageName: 'memories',
  ),
)
class BiometricLockStatus {
  BiometricLockStatus({
    required this.isSupported,
    required this.isEnrolled,
  });

  final bool isSupported;
  final bool isEnrolled;
}

@HostApi()
abstract class BiometricLockApi {
  @async
  BiometricLockStatus getStatus();

  @async
  bool authenticate(String reason);
}