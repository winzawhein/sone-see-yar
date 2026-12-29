class LoginInput {
  const LoginInput({
    this.email,
    this.phone,
    required this.password,
    this.deviceName,
    this.platform,
    this.appVersion,
  }) : assert(
         (email != null && phone == null) || (email == null && phone != null),
         'Provide either email or phone, not both.',
       );

  final String? email;
  final String? phone;
  final String password;
  final String? deviceName;
  final String? platform;
  final String? appVersion;

  bool get isEmail => email != null;
}
