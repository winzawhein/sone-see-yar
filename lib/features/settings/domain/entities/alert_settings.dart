import '../../../../core/utils/dto_parse.dart';

class AlertSettings {
  const AlertSettings({required this.marketing});

  final bool marketing;

  static AlertSettings fromJson(Object? raw) {
    final map = asMap(raw, 'notification settings');
    return AlertSettings(marketing: asBool(map, 'marketing', fallback: true));
  }

  AlertSettings copyWith({bool? marketing}) =>
      AlertSettings(marketing: marketing ?? this.marketing);
}

class AlertSettingsMutation {
  const AlertSettingsMutation({required this.settings, this.message});

  final AlertSettings settings;
  final String? message;
}
