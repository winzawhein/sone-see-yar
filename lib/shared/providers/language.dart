import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final languageProvider = NotifierProvider<Language, String>(Language.new);

class Language extends Notifier<String> {
  @override
  String build() => 'en';
  Future<void> restore() async {
    state = await SharedPreferencesAsync().getString('language') == 'my'
        ? 'my'
        : 'en';
  }

  Future<void> toggle() async {
    state = state == 'my' ? 'en' : 'my';
    await SharedPreferencesAsync().setString('language', state);
  }
}
