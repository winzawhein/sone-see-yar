class OtpChallenge {
  const OtpChallenge({
    this.phone,
    this.email,
    required this.expiresIn,
    required this.resendAfter,
  });

  final String? phone;
  final String? email;
  final int expiresIn;
  final int resendAfter;
}
