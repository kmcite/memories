import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:memories/business/app_router.dart';
import 'package:memories/utils/di.dart';

class LockedScreen extends AppScreen {
  const LockedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final locking = context.lockingMechanism;
    locking.biometricLock.status();
    final canUseBiometric = locking.canOfferBiometricUnlock;

    return _LockedScreen(offerBiometricUnlock: canUseBiometric);
  }
}

class _LockedScreen extends StatefulWidget {
  const _LockedScreen({required this.offerBiometricUnlock});

  final bool offerBiometricUnlock;

  @override
  State<_LockedScreen> createState() => _LockedScreenState();
}

class _LockedScreenState extends State<_LockedScreen> {
  var _biometricBusy = false;

  @override
  void initState() {
    super.initState();
    if (widget.offerBiometricUnlock) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _unlockWithBiometric());
    }
  }

  @override
  void didUpdateWidget(_LockedScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.offerBiometricUnlock && !oldWidget.offerBiometricUnlock) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _unlockWithBiometric());
    }
  }

  Future<void> _unlockWithBiometric() async {
    if (_biometricBusy || !widget.offerBiometricUnlock || !mounted) return;
    setState(() => _biometricBusy = true);
    await context.lockingMechanism.unlockWithBiometric();
    if (mounted) setState(() => _biometricBusy = false);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final locking = context.lockingMechanism;
    final typedPassword = locking.typedPassword();
    final name = locking.profile()?.username ?? '';

    return GlassScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: GlassContainer.card(
                surfaceStyle: GlassSurfaceStyle.solid,
                padding: const EdgeInsets.all(28),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        CupertinoIcons.lock,
                        size: 48,
                        color: scheme.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        name.isEmpty ? 'Memories is locked' : 'Hi, $name',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.offerBiometricUnlock
                            ? 'Use biometrics or your app password to continue.'
                            : 'Enter your app password to continue.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (widget.offerBiometricUnlock) ...[
                        const SizedBox(height: 24),
                        GlassButton.custom(
                          onTap: _unlockWithBiometric,
                          enabled: !_biometricBusy,
                          height: 48,
                          label: _biometricBusy
                              ? 'Checking…'
                              : 'Unlock with biometrics',
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.fingerprint, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                _biometricBusy
                                    ? 'Checking…'
                                    : 'Unlock with biometrics',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: GlassDivider(
                                color: scheme.outlineVariant,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                'or',
                                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            Expanded(
                              child: GlassDivider(
                                color: scheme.outlineVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      GlassPasswordField(
                        placeholder: 'Password',
                        onChanged: locking.typedPassword.set,
                        onSubmitted: (_) {
                          if (locking.isUnlockAllowed.value) {
                            locking.unlock();
                          }
                        },
                      ),
                      const SizedBox(height: 20),
                      GlassButton.custom(
                        onTap: locking.unlock,
                        enabled: typedPassword.trim().isNotEmpty,
                        height: 50,
                        label: 'Unlock with password',
                        style: GlassButtonStyle.prominent,
                        child: const Text('Unlock with password'),
                      ),
                      const SizedBox(height: 12),
                      GlassButton.custom(
                        onTap: () => _confirmReset(context),
                        height: 40,
                        label: 'Forgot password?',
                        style: GlassButtonStyle.transparent,
                        child: Text(
                          'Forgot password?',
                          style: TextStyle(color: scheme.primary),
                        ),
                      ),
                    ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await GlassDialog.show<bool>(
      context: context,
      barrierDismissible: true,
      title: 'Set up again?',
      message:
          'Your memories stay on this device, but you will need to choose a '
          'new name and password. This only clears your lock settings.',
      actions: [
        GlassDialogAction(
          label: 'Cancel',
          onPressed: () => Navigator.pop(context, false),
        ),
        GlassDialogAction(
          label: 'Continue',
          isPrimary: true,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    );
    if (confirmed == true && context.mounted) {
      await context.lockingMechanism.clearProfileAndReturnToSetup();
    }
  }
}
