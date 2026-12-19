class OtpChallenge {
  const OtpChallenge({
    required this.phone,
    required this.expiresIn,
    required this.resendAfter,
  });

  final String phone;
  final int expiresIn;
  final int resendAfter;
}
