import '../../../../core/utils/dto_parse.dart';

class Device {
  const Device({
    required this.id,
    required this.deviceName,
    required this.platform,
    required this.appVersion,
    required this.pushEnabled,
    required this.isCurrent,
    this.lastSeenAt,
    this.createdAt,
  });

  final String id;
  final String deviceName;
  final String platform;
  final String appVersion;
  final bool pushEnabled;
  final bool isCurrent;
  final DateTime? lastSeenAt;
  final DateTime? createdAt;

  static Device fromJson(Object? raw) {
    final map = asMap(raw, 'device');
    return Device(
      id: asString(map, 'id', label: 'device'),
      deviceName: asOptionalString(map, 'device_name') ?? 'Device',
      platform: asOptionalString(map, 'platform') ?? '',
      appVersion: asOptionalString(map, 'app_version') ?? '',
      pushEnabled: asBool(map, 'push_enabled'),
      isCurrent: asBool(map, 'is_current'),
      lastSeenAt: asOptionalDate(map, 'last_seen_at'),
      createdAt: asOptionalDate(map, 'created_at'),
    );
  }
}
