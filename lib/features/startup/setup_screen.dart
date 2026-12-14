import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:memories/business/app_router.dart';
import 'package:memories/utils/di.dart';

class SetupScreen extends AppScreen {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final biometric = context.lockingMechanism.biometricLock;
    biometric.status();
    final canUseBiometrics = biometric.canUseDeviceLock;

    return GlassScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _SetupForm(canOfferBiometricUnlock: canUseBiometrics),
            ),
          ),
        ),
      ),
    );
  }
}

class _SetupForm extends StatefulWidget {
  const _SetupForm({required this.canOfferBiometricUnlock});

  final bool canOfferBiometricUnlock;

  @override
  State<_SetupForm> createState() => _SetupFormState();
}

class _SetupFormState extends State<_SetupForm> {
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _submitting = false;
  bool _enableBiometricUnlock = false;
  String? _nameError;
  String? _passwordError;
  String? _confirmPasswordError;

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  bool _validate() {
    setState(() {
      _nameError = _name.text.trim().isEmpty ? 'Please enter a name' : null;
      _passwordError = _password.text.length < 4
          ? 'Use at least 4 characters'
          : null;
      _confirmPasswordError =
          _confirmPassword.text != _password.text
              ? 'Passwords do not match'
              : null;
    });
    return _nameError == null &&
        _passwordError == null &&
        _confirmPasswordError == null;
  }

  void _clearFieldErrors() {
    if (_nameError != null ||
        _passwordError != null ||
        _confirmPasswordError != null) {
      setState(() {
        _nameError = null;
        _passwordError = null;
        _confirmPasswordError = null;
      });
    }
  }

  Future<void> _submit() async {
    if (_submitting || !_validate()) return;
    setState(() => _submitting = true);
    await context.lockingMechanism.completeSetup(
      username: _name.text.trim(),
      password: _password.text,
      enableBiometricUnlock:
          widget.canOfferBiometricUnlock && _enableBiometricUnlock,
    );
  }

  Widget _fieldWithError(Widget field, String? error) {
    if (error == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        field,
        Padding(
          padding: const EdgeInsets.only(left: 16, top: 6),
          child: Text(
            error,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
  final scheme = theme.colorScheme;

    return GlassContainer.card(
      surfaceStyle: GlassSurfaceStyle.solid,
      padding: const EdgeInsets.all(24),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              CupertinoIcons.book,
              size: 56,
              color: scheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Welcome to Memories',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Everything stays on this device. Set a display name and a '
              'password to lock the app when you step away.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            _InfoRow(
              icon: CupertinoIcons.phone,
              text: 'No account or cloud sign-in',
            ),
            _InfoRow(
              icon: CupertinoIcons.lock,
              text: 'Password protects your vault on this phone',
            ),
            const SizedBox(height: 24),
            _fieldWithError(
              GlassTextField(
                controller: _name,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                placeholder: 'Your name',
                prefixIcon: const Icon(CupertinoIcons.person),
                enabled: !_submitting,
                onChanged: (_) => _clearFieldErrors(),
              ),
              _nameError,
            ),
            const SizedBox(height: 16),
            _fieldWithError(
              GlassPasswordField(
                controller: _password,
                placeholder: 'App password',
                textInputAction: TextInputAction.next,
                enabled: !_submitting,
                onChanged: (_) => _clearFieldErrors(),
              ),
              _passwordError,
            ),
            const SizedBox(height: 16),
            _fieldWithError(
              GlassPasswordField(
                controller: _confirmPassword,
                placeholder: 'Confirm password',
                textInputAction: TextInputAction.done,
                enabled: !_submitting,
                onChanged: (_) => _clearFieldErrors(),
                onSubmitted: (_) => _submit(),
              ),
              _confirmPasswordError,
            ),
            if (widget.canOfferBiometricUnlock) ...[
              const SizedBox(height: 8),
              GlassListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.fingerprint, color: scheme.primary),
                title: const Text('Unlock with biometrics'),
                subtitle: const Text(
                  'Use fingerprint, face, or your device PIN when opening '
                  'the app.',
                ),
                trailing: GlassSwitch(
                  value: _enableBiometricUnlock,
                  onChanged: _submitting
                      ? null
                      : (on) => setState(() => _enableBiometricUnlock = on),
                ),
                onTap: _submitting
                    ? null
                    : () => setState(
                        () => _enableBiometricUnlock = !_enableBiometricUnlock,
                      ),
              ),
            ],
            const SizedBox(height: 24),
            GlassButton.custom(
              onTap: _submit,
              enabled: !_submitting,
              height: 50,
              label: _submitting ? 'Setting up…' : 'Continue',
              style: GlassButtonStyle.prominent,
              child: Text(_submitting ? 'Setting up…' : 'Continue'),
            ),
          ],
        ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
