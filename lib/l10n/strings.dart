import 'package:flutter/widgets.dart';

import 'zh.dart';

String localizedText(String locale, String en, String my, [String? zh]) =>
    switch (locale) {
      'my' => my,
      'zh' => zh ?? simplifiedChinese[en] ?? en,
      _ => en,
    };

extension LocalText on BuildContext {
  String tr(String en, String my, [String? zh]) =>
      localizedText(Localizations.localeOf(this).languageCode, en, my, zh);

  /// Translates API-provided English copy (categories, attributes, options).
  /// English and Myanmar pass through because the API already localizes them.
  String trTerm(String value) {
    if (Localizations.localeOf(this).languageCode != 'zh') return value;
    return categoryTermsChinese[value] ?? simplifiedChinese[value] ?? value;
  }
}
