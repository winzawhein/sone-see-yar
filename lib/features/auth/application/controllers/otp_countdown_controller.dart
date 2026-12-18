import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

final otpCountdownProvider =
    NotifierProvider.autoDispose<OtpCountdownController, OtpCountdownState>(
      OtpCountdownController.new,
    );

class OtpCountdownState {
  const OtpCountdownState({
    this.resendRemaining = 0,
    this.expiresRemaining = 0,
    this.tokenRemaining = 0,
    this.verifyRemaining = 0,
  });

  final int resendRemaining;
  final int expiresRemaining;
  final int tokenRemaining;
  final int verifyRemaining;

  bool get canResend => resendRemaining <= 0;
  bool get canVerify => verifyRemaining <= 0;

  OtpCountdownState copyWith({
    int? resendRemaining,
    int? expiresRemaining,
    int? tokenRemaining,
    int? verifyRemaining,
  }) => OtpCountdownState(
    resendRemaining: resendRemaining ?? this.resendRemaining,
    expiresRemaining: expiresRemaining ?? this.expiresRemaining,
    tokenRemaining: tokenRemaining ?? this.tokenRemaining,
    verifyRemaining: verifyRemaining ?? this.verifyRemaining,
  );
}

class OtpCountdownController extends Notifier<OtpCountdownState> {
  Timer? _timer;

  @override
  OtpCountdownState build() {
    ref.onDispose(() {
      _timer?.cancel();
      _timer = null;
    });
    return const OtpCountdownState();
  }

  void start({required int resendAfter, required int expiresIn}) {
    state = OtpCountdownState(
      resendRemaining: resendAfter < 0 ? 0 : resendAfter,
      expiresRemaining: expiresIn < 0 ? 0 : expiresIn,
      tokenRemaining: state.tokenRemaining,
    );
    _ensureTimer();
  }

  void startResendOnly(int seconds) {
    state = state.copyWith(resendRemaining: seconds < 0 ? 0 : seconds);
    _ensureTimer();
  }

  void startVerifyOnly(int seconds) {
    state = state.copyWith(verifyRemaining: seconds < 0 ? 0 : seconds);
    _ensureTimer();
  }

  void startTokenExpiry(int seconds) {
    state = OtpCountdownState(
      resendRemaining: 0,
      expiresRemaining: 0,
      tokenRemaining: seconds < 0 ? 0 : seconds,
    );
    _ensureTimer();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    state = const OtpCountdownState();
  }

  void _ensureTimer() {
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final next = OtpCountdownState(
      resendRemaining: state.resendRemaining > 0
          ? state.resendRemaining - 1
          : 0,
      expiresRemaining: state.expiresRemaining > 0
          ? state.expiresRemaining - 1
          : 0,
      tokenRemaining: state.tokenRemaining > 0 ? state.tokenRemaining - 1 : 0,
      verifyRemaining: state.verifyRemaining > 0
          ? state.verifyRemaining - 1
          : 0,
    );
    state = next;
    if (next.resendRemaining == 0 &&
        next.expiresRemaining == 0 &&
        next.tokenRemaining == 0 &&
        next.verifyRemaining == 0) {
      _timer?.cancel();
      _timer = null;
    }
  }
}
