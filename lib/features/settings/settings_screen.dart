import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:memories/business/user_profile.dart';
import 'package:memories/features/settings/change_password_screen.dart';
import 'package:memories/utils/provider.dart';
import 'package:memories/utils/reactive.dart';
import 'package:memories/utils/di.dart';
import 'package:memories/features/widgets.dart';
import 'package:memories/business/app_router.dart';

class SettingsScreen extends AppScreen {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final displayName = context.userProfile.displayName();
    return _SettingsView(displayName: displayName);
  }
}

class _SettingsView extends StatefulWidget {
  const _SettingsView({required this.displayName});

  final String displayName;

  @override
  State<_SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<_SettingsView> {
  final _titleController = GlassLargeTitleController();

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      appBar: GlassAppBar.pinned(
        title: const Text('Settings'),
        largeTitleController: _titleController,
      ),
      body: CustomScrollView(
        controller: _titleController.scrollController,
        slivers: [
          GlassLargeTitle(
            text: 'Settings',
            controller: _titleController,
          ),
          SliverList.list(
            children: [
              const SectionHeader('Appearance'),
              GlassGroupedSection(
                surfaceStyle: GlassSurfaceStyle.solid,
                margin: const EdgeInsets.only(bottom: 24),
                children: const [_DarkModeTile()],
              ),
              const SectionHeader('You'),
              GlassGroupedSection(
                surfaceStyle: GlassSurfaceStyle.solid,
                margin: const EdgeInsets.only(bottom: 12),
                children: [
                  _ProfileTile(displayName: widget.displayName),
                ],
              ),
              GlassGroupedSection(
                surfaceStyle: GlassSurfaceStyle.solid,
                margin: const EdgeInsets.only(bottom: 24),
                children: const [_ChangePasswordTile()],
              ),
              const SectionHeader('Security'),
              const AutoLockSwitchTile(),
              const BiometricUnlockSwitchTile(),
              const SectionHeader('About'),
              GlassGroupedSection(
                surfaceStyle: GlassSurfaceStyle.solid,
                children: const [_AboutTile()],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DarkModeTile extends Consumer {
  const _DarkModeTile();

  @override
  Widget build(BuildContext context) {
    final dark = context.dark.dark();
    final scheme = Theme.of(context).colorScheme;
    return GlassListTile(
      leading: Icon(
        dark ? CupertinoIcons.moon : CupertinoIcons.sun_max,
        color: scheme.primary,
      ),
      title: const Text('Dark mode'),
      trailing: GlassSwitch(
        value: dark,
        onChanged: (_) => context.dark.toggle(),
      ),
      onTap: () => context.dark.toggle(),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({required this.displayName});

  final String displayName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassListTile(
      onTap: () => context.router.push(const EditProfileScreen()),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          shape: BoxShape.circle,
        ),
        child: Icon(
          CupertinoIcons.person,
          size: 22,
          color: scheme.onPrimaryContainer,
        ),
      ),
      title: Text(displayName.isEmpty ? 'Display name' : displayName),
      subtitle: const Text('Change how your name appears'),
      trailing: GlassListTile.chevron,
    );
  }
}

class _ChangePasswordTile extends StatelessWidget {
  const _ChangePasswordTile();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassListTile(
      onTap: () => context.router.push(const ChangePasswordScreen()),
      leading: Icon(CupertinoIcons.lock, color: scheme.primary),
      title: const Text('Change app password'),
      trailing: GlassListTile.chevron,
    );
  }
}

class _AboutTile extends Consumer {
  const _AboutTile();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassListTile(
      leading: Icon(CupertinoIcons.info, color: scheme.primary),
      title: const Text('Memories'),
      subtitle: Text(
        'Version ${context.packageInfo.version} '
        '(${context.packageInfo.buildNumber}) · on-device only',
      ),
    );
  }
}

class AutoLockSwitchTile extends Consumer {
  const AutoLockSwitchTile({super.key});

  @override
  Widget build(BuildContext context) {
    final locking = context.lockingMechanism;
    final enabled = locking.autoLockOnBackground();
    final scheme = Theme.of(context).colorScheme;

    return GlassGroupedSection(
      surfaceStyle: GlassSurfaceStyle.solid,
      margin: const EdgeInsets.only(bottom: 12),
      children: [
        GlassListTile(
          leading: Icon(CupertinoIcons.shield, color: scheme.primary),
          title: const Text('Lock when leaving the app'),
          subtitle: const Text(
            'Require your password again when Memories goes to the background',
          ),
          trailing: GlassSwitch(
            value: enabled,
            onChanged: (on) => locking.setAutoLockOnBackground(on),
          ),
          onTap: () => locking.setAutoLockOnBackground(!enabled),
        ),
      ],
    );
  }
}

class BiometricUnlockSwitchTile extends Consumer {
  const BiometricUnlockSwitchTile({super.key});

  @override
  Widget build(BuildContext context) {
    final locking = context.lockingMechanism;
    final enabled = locking.biometricUnlockEnabled();
    final busy = locking.biometricUnlockBusy();
    final ready = locking.biometricDeviceReady();

    return _BiometricUnlockSwitchContent(
      enabled: enabled,
      busy: busy,
      ready: ready,
      onToggle: locking.toggleBiometricUnlock,
      onRequestStatusRefresh: locking.biometricLock.refreshStatus,
    );
  }
}

class _BiometricUnlockSwitchContent extends StatefulWidget {
  const _BiometricUnlockSwitchContent({
    required this.enabled,
    required this.busy,
    required this.ready,
    required this.onToggle,
    required this.onRequestStatusRefresh,
  });

  final bool enabled;
  final bool busy;
  final bool ready;
  final Future<bool> Function(bool enabled) onToggle;
  final Future<void> Function() onRequestStatusRefresh;

  @override
  State<_BiometricUnlockSwitchContent> createState() =>
      _BiometricUnlockSwitchContentState();
}

class _BiometricUnlockSwitchContentState
    extends State<_BiometricUnlockSwitchContent> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onRequestStatusRefresh();
    });
  }

  Future<void> _handleToggle(bool on) async {
    final ok = await widget.onToggle(on);
    if (!context.mounted) return;
    if (!ok && on) {
      GlassToast.show(
        context,
        message: 'Biometric unlock was not enabled',
        type: GlassToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final subtitle = widget.busy
        ? 'Waiting for device confirmation…'
        : widget.ready
        ? 'Open Memories with fingerprint, face, or device PIN'
        : 'Set up biometrics or a device PIN in system settings to use this';
    final interactive = widget.ready && !widget.busy;

    return GlassGroupedSection(
      surfaceStyle: GlassSurfaceStyle.solid,
      margin: const EdgeInsets.only(bottom: 24),
      children: [
        GlassListTile(
          leading: widget.busy
              ? GlassProgressIndicator.circular(
                  size: 22,
                  strokeWidth: 2,
                  color: scheme.primary,
                )
              : Icon(Icons.fingerprint, color: scheme.primary),
          title: const Text('Biometric unlock'),
          subtitle: Text(subtitle),
          trailing: GlassSwitch(
            value: widget.enabled,
            onChanged: !interactive ? null : _handleToggle,
          ),
          onTap: !interactive ? null : () => _handleToggle(!widget.enabled),
        ),
      ],
    );
  }
}

class EditProfile {
  EditProfile(this.router, this.userProfile);

  final MemoriesRouter router;
  final UserProfile userProfile;
  final name = signal('');

  void cancel() {
    router.pop();
  }

  void save() {
    userProfile.updateName(name());
    router.pop();
  }
}

final editProfileProvider = provider(
  (f) => EditProfile(
    routerProvider(f),
    userProfileProvider(f),
  ),
);

class EditProfileScreen extends AppScreen {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final current = context.userProfile.displayName();
    if (context.editProfile.name().isEmpty && current.isNotEmpty) {
      context.editProfile.name.set(current);
    }

    return GlassScaffold(
      appBar: GlassAppBar.pinned(title: const Text('Your name')),
      extendBody: false,
      body: _EditProfileForm(
        initialName: context.editProfile.name().isEmpty
            ? current
            : context.editProfile.name(),
        onChanged: context.editProfile.name.set,
        onCancel: () => context.editProfile.cancel(),
        onSave: () => context.editProfile.save(),
      ),
    );
  }
}

class _EditProfileForm extends StatefulWidget {
  const _EditProfileForm({
    required this.initialName,
    required this.onChanged,
    required this.onCancel,
    required this.onSave,
  });

  final String initialName;
  final ValueChanged<String> onChanged;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  State<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<_EditProfileForm> {
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassTextField(
            controller: _name,
            onChanged: widget.onChanged,
            textCapitalization: TextCapitalization.words,
            placeholder: 'Display name',
            prefixIcon: const Icon(CupertinoIcons.person),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: GlassButton.custom(
                  onTap: widget.onCancel,
                  height: 48,
                  label: 'Cancel',
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GlassButton.custom(
                  onTap: widget.onSave,
                  height: 48,
                  label: 'Save',
                  style: GlassButtonStyle.prominent,
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
