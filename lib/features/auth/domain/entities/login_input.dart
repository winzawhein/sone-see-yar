class LoginInput {
  const LoginInput({
    required this.phone,
    required this.password,
    this.deviceName,
    this.platform,
    this.appVersion,
  });

  final String phone;
  final String password;
  final String? deviceName;
  final String? platform;
  final String? appVersion;
}
