class RegisteredDevice {
  const RegisteredDevice({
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
}
