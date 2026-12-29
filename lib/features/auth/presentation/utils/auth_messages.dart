import 'package:flutter/widgets.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../l10n/strings.dart';
import '../../application/auth_copy.dart';

String authLocale(BuildContext context) =>
    Localizations.localeOf(context).languageCode;

String localAuthError(BuildContext context, String key) =>
    authText(authLocale(context), key);

String authFailureMessage(BuildContext context, AppFailure failure) {
  final server = failure.message;
  if (server != null && server.isNotEmpty) return server;
  final locale = authLocale(context);
  if (failure.code == 'OTP_TOO_MANY_ATTEMPTS') {
    return authText(locale, 'otp_too_many');
  }
  if (failure.code == 'TOKEN_INVALID') {
    return authText(locale, 'token_invalid');
  }
  if (failure.code == 'ACCOUNT_SUSPENDED') {
    return authText(locale, 'suspended');
  }
  if (failure.code == 'AUTH_METHOD_DISABLED') {
    return authText(locale, 'auth_method_disabled');
  }
  if (failure.code == 'EMAIL_NOT_VERIFIED') {
    return authText(locale, 'email_not_verified');
  }
  if (failure.code == 'EMAIL_ALREADY_REGISTERED') {
    return authText(locale, 'email_already_registered');
  }
  if (failure.code == 'GOOGLE_SIGN_IN_UNAVAILABLE') {
    return authText(locale, 'google_unavailable');
  }
  if (failure.code == 'GOOGLE_SIGN_IN_FAILED' ||
      failure.code == 'GOOGLE_TOKEN_INVALID') {
    return authText(locale, 'google_failed');
  }
  return switch (failure.kind) {
    FailureKind.offline => context.tr(
      'Could not connect. Check your connection and try again.',
      'ချိတ်ဆက်၍ မရပါ။ အင်တာနက်စစ်ပြီး ထပ်မံကြိုးစားပါ။',
    ),
    FailureKind.rateLimited => context.tr(
      'Too many requests. Please wait and try again.',
      'တောင်းဆိုမှု များလွန်းပါသည်။ ခဏစောင့်ပြီး ထပ်စမ်းပါ။',
    ),
    FailureKind.invalidResponse => context.tr(
      'Unexpected response. Please try again.',
      'မမျှော်လင့်သော တုံ့ပြန်မှုဖြစ်ပါသည်။ ထပ်မံကြိုးစားပါ။',
    ),
    FailureKind.maintenance || FailureKind.updateRequired => context.tr(
      'The service is temporarily unavailable. Please try again.',
      'ဝန်ဆောင်မှုကို ခေတ္တရပ်ထားပါသည်။ ထပ်မံကြိုးစားပါ။',
    ),
    FailureKind.server => context.tr(
      'Server error. Please try again.',
      'ဆာဗာ အမှားဖြစ်ပါသည်။ ထပ်မံကြိုးစားပါ။',
    ),
    FailureKind.validation =>
      failure.fieldMessage ??
          context.tr(
            'Please check your details and try again.',
            'အချက်အလက်များ ပြန်စစ်ပြီး ထပ်မံကြိုးစားပါ။',
          ),
    FailureKind.unauthorized ||
    FailureKind.forbidden ||
    FailureKind.notFound ||
    FailureKind.conflict => context.tr(
      'Something went wrong. Please try again.',
      'တစ်ခုခု မှားယွင်းသွားပါသည်။ ထပ်မံကြိုးစားပါ။',
    ),
  };
}

String formatCountdown(int seconds) {
  final value = seconds < 0 ? 0 : seconds;
  final minutes = value ~/ 60;
  final remainder = value % 60;
  return '${minutes.toString().padLeft(2, '0')}:${remainder.toString().padLeft(2, '0')}';
}
