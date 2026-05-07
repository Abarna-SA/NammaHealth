import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const _themeKey = 'theme_mode';

class ThemeNotifier extends StateNotifier<ThemeMode> {
  final FlutterSecureStorage _storage;
  ThemeNotifier(this._storage) : super(ThemeMode.dark);

  Future<void> load() async {
    final saved = await _storage.read(key: _themeKey);
    if (saved == null) return;
    switch (saved) {
      case 'light':
        state = ThemeMode.light;
        break;
      case 'system':
        state = ThemeMode.system;
        break;
      default:
        state = ThemeMode.dark;
    }
  }

  Future<void> setTheme(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light  => 'light',
      ThemeMode.system => 'system',
      _               => 'dark',
    };
    await _storage.write(key: _themeKey, value: value);
    state = mode;
  }
}

final themeNotifierProvider =
    StateNotifierProvider<ThemeNotifier, ThemeMode>((ref) {
  const storage = FlutterSecureStorage();
  final notifier = ThemeNotifier(storage);
  notifier.load();
  return notifier;
});
