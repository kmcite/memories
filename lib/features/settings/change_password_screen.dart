import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:memories/business/app_router.dart';
import 'package:memories/utils/di.dart';

class ChangePasswordScreen extends AppScreen {
  const ChangePasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      appBar: GlassAppBar.pinned(title: const Text('Change app password')),
      extendBody: false,
      body: const SafeArea(child: _ChangePasswordForm()),
    );
  }
}

class _ChangePasswordForm extends StatefulWidget {
  const _ChangePasswordForm();

  @override
  State<_ChangePasswordForm> createState() => _ChangePasswordFormState();
}

class _ChangePasswordFormState extends State<_ChangePasswordForm> {
  final _current = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _currentError;
  String? _newPasswordError;
  String? _confirmError;

  @override
  void dispose() {
    _current.dispose();
    _newPassword.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool _validate() {
    setState(() {
      _currentError =
          _current.text.isEmpty ? 'Required' : null;
      _newPasswordError = _newPassword.text.length < 4
          ? 'Use at least 4 characters'
          : null;
      _confirmError = _confirm.text != _newPassword.text
          ? 'Passwords do not match'
          : null;
    });
    return _currentError == null &&
        _newPasswordError == null &&
        _confirmError == null;
  }

  void _clearFieldErrors() {
    if (_currentError != null ||
        _newPasswordError != null ||
        _confirmError != null) {
      setState(() {
        _currentError = null;
        _newPasswordError = null;
        _confirmError = null;
      });
    }
  }

  Future<void> _submit() async {
    if (_busy || !_validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await context.lockingMechanism.changePassword(
      currentPassword: _current.text,
      newPassword: _newPassword.text,
    );
    if (!mounted) return;
    if (ok) {
      GlassToast.show(
        context,
        message: 'Password updated',
        type: GlassToastType.success,
      );
      context.router.pop();
      return;
    }
    setState(() {
      _busy = false;
      _error = 'Current password is incorrect.';
    });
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
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _fieldWithError(
            GlassPasswordField(
              controller: _current,
              placeholder: 'Current password',
              enabled: !_busy,
              onChanged: (_) => _clearFieldErrors(),
            ),
            _currentError,
          ),
          const SizedBox(height: 16),
          _fieldWithError(
            GlassPasswordField(
              controller: _newPassword,
              placeholder: 'New password',
              enabled: !_busy,
              onChanged: (_) => _clearFieldErrors(),
            ),
            _newPasswordError,
          ),
          const SizedBox(height: 16),
          _fieldWithError(
            GlassPasswordField(
              controller: _confirm,
              placeholder: 'Confirm new password',
              enabled: !_busy,
              onChanged: (_) => _clearFieldErrors(),
            ),
            _confirmError,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 24),
          GlassButton.custom(
            onTap: _submit,
            enabled: !_busy,
            height: 50,
            label: _busy ? 'Saving…' : 'Update password',
            style: GlassButtonStyle.prominent,
            child: Text(_busy ? 'Saving…' : 'Update password'),
          ),
        ],
      ),
    );
  }
}
