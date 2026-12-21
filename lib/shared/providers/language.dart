import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const languageNames = {'en': 'English', 'my': 'မြန်မာ', 'zh': '简体中文'};

String supportedLanguage(String? value) =>
    languageNames.containsKey(value) ? value! : 'en';

// The API currently accepts only English and Burmese.
String apiLanguage(String locale) => locale == 'my' ? 'my' : 'en';

final languageProvider = NotifierProvider<Language, String>(Language.new);

class Language extends Notifier<String> {
  static const _key = 'language';

  @override
  String build() => 'en';

  Future<void> restore() async {
    try {
      state = supportedLanguage(await SharedPreferencesAsync().getString(_key));
    } catch (_) {
      state = 'en';
    }
  }

  Future<void> setLocale(String locale) async {
    state = supportedLanguage(locale);
    try {
      await SharedPreferencesAsync().setString(_key, state);
    } catch (_) {
      /* In-memory locale still changes immediately. */
    }
  }
}
