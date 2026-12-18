import 'package:flutter/widgets.dart';

extension LocalText on BuildContext {
  String tr(String en, String my) =>
      Localizations.localeOf(this).languageCode == 'my' ? my : en;
}
