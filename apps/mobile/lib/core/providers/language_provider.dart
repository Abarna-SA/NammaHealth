import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const _langKey = 'app_language';

class LanguageNotifier extends StateNotifier<String> {
  final FlutterSecureStorage _storage;
  LanguageNotifier(this._storage) : super('en');

  Future<void> load() async {
    final lang = await _storage.read(key: _langKey);
    if (lang != null) state = lang;
  }

  Future<void> setLanguage(String lang) async {
    await _storage.write(key: _langKey, value: lang);
    state = lang;
  }
}

final languageProvider = StateNotifierProvider<LanguageNotifier, String>((ref) {
  const storage = FlutterSecureStorage();
  final notifier = LanguageNotifier(storage);
  notifier.load(); // load persisted language on startup
  return notifier;
});

// ── Translation helper ────────────────────────────────────────────────────────
class L {
  final String lang;
  const L(this.lang);

  bool get isTamil => lang == 'ta';

  String t(String en, String ta) => isTamil ? ta : en;
}
