abstract interface class DeviceRegistrar {
  Future<void> registerPushDevice({
    required String fcmToken,
    required String platform,
    required String appVersion,
  });
}
