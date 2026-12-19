import 'app_failure.dart';

class MappedFailure {
  const MappedFailure({
    required this.kind,
    this.formMessage,
    this.fieldErrors = const {},
    this.retryAfterSeconds,
    this.attemptsRemaining,
    this.requiresRelogin = false,
    this.startsOverFlow = false,
    this.code,
  });

  final FailureKind kind;
  final String? formMessage;
  final Map<String, List<String>> fieldErrors;
  final int? retryAfterSeconds;
  final int? attemptsRemaining;
  final bool requiresRelogin;
  final bool startsOverFlow;
  final String? code;
}

MappedFailure mapFailure(AppFailure failure) {
  final code = failure.code;
  final retryAfter = failure.retryAfter;
  final attempts = failure.attemptsRemaining;
  final fields = Map<String, List<String>>.unmodifiable(
    failure.fieldErrors,
  );
  var formMessage = failure.message;

  if (code == 'OTP_INVALID') {
    final base = formMessage ?? 'The verification code is incorrect.';
    if (attempts != null) {
      formMessage = '$base $attempts attempts remaining.';
    }
  }

  return MappedFailure(
    kind: failure.kind,
    formMessage: formMessage,
    fieldErrors: fields,
    retryAfterSeconds: retryAfter,
    attemptsRemaining: attempts,
    requiresRelogin:
        code == 'UNAUTHENTICATED' ||
        (failure.isUnauthorized && code != 'INVALID_CREDENTIALS'),
    startsOverFlow: code == 'TOKEN_INVALID',
    code: code,
  );
}
