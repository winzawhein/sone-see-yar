import 'package:sone_see_yar/shared/models/payload.dart';

import '../entities/alert_settings.dart';

abstract interface class SettingsRepository {
  Future<Payload> preferences({Fields query = const {}});
  Future<Payload> update({Fields body = const {}});
}

/// Typed alert-settings operations over the raw endpoint contract.
extension SettingsRepositoryTyped on SettingsRepository {
  Future<AlertSettings> fetchAlertSettings() async {
    final payload = await preferences();
    return AlertSettings.fromJson(payload.data);
  }

  Future<AlertSettingsMutation> saveAlertSettings(bool marketing) async {
    final payload = await update(body: {'marketing': marketing});
    return AlertSettingsMutation(
      settings: AlertSettings.fromJson(payload.data),
      message: payload.message,
    );
  }
}
