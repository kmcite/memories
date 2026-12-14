import 'package:flutter/material.dart';
import 'package:memories/services/preferences.dart';
import 'package:memories/utils/provider.dart';
import 'package:memories/utils/reactive.dart';

final darkProvider = provider(
  (f) => Dark(preferencesProvider(f))..init(),
);

class Dark {
  Dark(this.preferences);

  final Preferences preferences;
  final dark = signal(false);

  ThemeMode get themeMode => dark.value ? ThemeMode.dark : ThemeMode.light;

  void init() {
    preferences.getBool(PreferenceKeys.darkMode).then(dark.set);
  }

  void toggle() {
    dark.set(!dark.value);
    preferences.setBool(PreferenceKeys.darkMode, dark.value);
  }
}