import 'package:memories/business/locking_mechanism.dart';
import 'package:memories/utils/provider.dart';
import 'package:memories/utils/reactive.dart';

final userProfileProvider = provider(
  (context) => UserProfile(
    lockingMechanismProvider(context),
  ),
);

class UserProfile {
  UserProfile(this.lockingMechanism) {
    effect(() {
      final local = lockingMechanism.profile();
      displayName.set(local?.username ?? '');
    });
  }

  final LockingMechanism lockingMechanism;
  final displayName = signal('');

  void updateName(String name) {
    lockingMechanism.updateDisplayName(name.trim());
  }
}