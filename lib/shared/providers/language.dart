import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final languageProvider = NotifierProvider<Language, String>(Language.new);

class Language extends Notifier<String> {
  static const _key = 'language';

  @override
  String build() => 'en';

  Future<void> restore() async {
    try {
      state = await SharedPreferencesAsync().getString(_key) == 'my'
          ? 'my'
          : 'en';
    } catch (_) {
      state = 'en';
    }
  }

  Future<void> setLocale(String locale) async {
    state = locale == 'my' ? 'my' : 'en';
    try {
      await SharedPreferencesAsync().setString(_key, state);
    } catch (_) {
      /* In-memory locale still changes immediately. */
    }
  }

  Future<void> toggle() async {
    await setLocale(state == 'my' ? 'en' : 'my');
  }
}
