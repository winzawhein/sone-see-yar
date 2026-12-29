import '../../../../core/errors/app_failure.dart';
import 'auth_method.dart';
import 'register_input.dart';

enum AuthFlowMode { register, resetPassword }

enum RegisterStep {
  identifier,
  otp,
  details;

  /// Backwards-compatible alias for the identifier step.
  static const phone = identifier;
}

enum ResetStep {
  identifier,
  otp,
  newPassword,
  done;

  /// Backwards-compatible alias for the identifier step.
  static const phone = identifier;
}

class RegisterDraft {
  const RegisterDraft({
    this.name = '',
    this.accountType = AccountTypes.individual,
    this.regionId,
    this.districtId,
    this.township,
    this.address = '',
    this.openingHours = '',
    this.description = '',
  });

  final String name;
  final String accountType;
  final int? regionId;
  final int? districtId;
  final String? township;
  final String address;
  final String openingHours;
  final String description;

  bool get isBusiness => accountType == AccountTypes.business;

  RegisterDraft copyWith({
    String? name,
    String? accountType,
    int? regionId,
    int? districtId,
    String? township,
    bool clearRegion = false,
    bool clearDistrict = false,
    bool clearTownship = false,
    String? address,
    String? openingHours,
    String? description,
  }) => RegisterDraft(
    name: name ?? this.name,
    accountType: accountType ?? this.accountType,
    regionId: clearRegion ? null : regionId ?? this.regionId,
    districtId: clearDistrict ? null : districtId ?? this.districtId,
    township: clearTownship ? null : township ?? this.township,
    address: address ?? this.address,
    openingHours: openingHours ?? this.openingHours,
    description: description ?? this.description,
  );
}

class AuthFlowState {
  const AuthFlowState({
    this.mode,
    this.method = AuthMethod.email,
    this.registerStep = RegisterStep.identifier,
    this.resetStep = ResetStep.identifier,
    this.phoneInput = '',
    this.emailInput = '',
    this.normalizedPhone,
    this.normalizedEmail,
    this.registrationToken,
    this.resetToken,
    this.resendAvailableAt,
    this.codeExpiresAt,
    this.tokenExpiresAt,
    this.submitting = false,
    this.resending = false,
    this.otpBlocked = false,
    this.dailyLimitReached = false,
    this.failure,
    this.fieldErrors = const {},
    this.notice,
    this.draft = const RegisterDraft(),
    this.attemptsRemaining,
    this.codeResetCounter = 0,
    this.formResetCounter = 0,
  });

  final AuthFlowMode? mode;
  final AuthMethod method;
  final RegisterStep registerStep;
  final ResetStep resetStep;
  final String phoneInput;
  final String emailInput;
  final String? normalizedPhone;
  final String? normalizedEmail;
  final String? registrationToken;
  final String? resetToken;
  final DateTime? resendAvailableAt;
  final DateTime? codeExpiresAt;
  final DateTime? tokenExpiresAt;
  final bool submitting;
  final bool resending;
  final bool otpBlocked;
  final bool dailyLimitReached;
  final AppFailure? failure;
  final Map<String, List<String>> fieldErrors;
  final String? notice;
  final RegisterDraft draft;
  final int? attemptsRemaining;
  final int codeResetCounter;
  final int formResetCounter;

  bool get isRegister => mode == AuthFlowMode.register;
  bool get isReset => mode == AuthFlowMode.resetPassword;
  bool get isEmail => method == AuthMethod.email;

  String get identifierInput => isEmail ? emailInput : phoneInput;
  String? get normalizedIdentifier =>
      isEmail ? normalizedEmail : normalizedPhone;
  String get identifierField => isEmail ? 'email' : 'phone';

  String? get token =>
      mode == AuthFlowMode.register ? registrationToken : resetToken;

  AuthFlowState copyWith({
    AuthFlowMode? mode,
    AuthMethod? method,
    RegisterStep? registerStep,
    ResetStep? resetStep,
    String? phoneInput,
    String? emailInput,
    String? normalizedPhone,
    bool clearNormalizedPhone = false,
    String? normalizedEmail,
    bool clearNormalizedEmail = false,
    String? registrationToken,
    bool clearRegistrationToken = false,
    String? resetToken,
    bool clearResetToken = false,
    DateTime? resendAvailableAt,
    bool clearResendAvailableAt = false,
    DateTime? codeExpiresAt,
    bool clearCodeExpiresAt = false,
    DateTime? tokenExpiresAt,
    bool clearTokenExpiresAt = false,
    bool? submitting,
    bool? resending,
    bool? otpBlocked,
    bool? dailyLimitReached,
    AppFailure? failure,
    bool clearFailure = false,
    Map<String, List<String>>? fieldErrors,
    String? notice,
    bool clearNotice = false,
    RegisterDraft? draft,
    int? attemptsRemaining,
    bool clearAttemptsRemaining = false,
    int? codeResetCounter,
    int? formResetCounter,
  }) => AuthFlowState(
    mode: mode ?? this.mode,
    method: method ?? this.method,
    registerStep: registerStep ?? this.registerStep,
    resetStep: resetStep ?? this.resetStep,
    phoneInput: phoneInput ?? this.phoneInput,
    emailInput: emailInput ?? this.emailInput,
    normalizedPhone: clearNormalizedPhone
        ? null
        : normalizedPhone ?? this.normalizedPhone,
    normalizedEmail: clearNormalizedEmail
        ? null
        : normalizedEmail ?? this.normalizedEmail,
    registrationToken: clearRegistrationToken
        ? null
        : registrationToken ?? this.registrationToken,
    resetToken: clearResetToken ? null : resetToken ?? this.resetToken,
    resendAvailableAt: clearResendAvailableAt
        ? null
        : resendAvailableAt ?? this.resendAvailableAt,
    codeExpiresAt: clearCodeExpiresAt
        ? null
        : codeExpiresAt ?? this.codeExpiresAt,
    tokenExpiresAt: clearTokenExpiresAt
        ? null
        : tokenExpiresAt ?? this.tokenExpiresAt,
    submitting: submitting ?? this.submitting,
    resending: resending ?? this.resending,
    otpBlocked: otpBlocked ?? this.otpBlocked,
    dailyLimitReached: dailyLimitReached ?? this.dailyLimitReached,
    failure: clearFailure ? null : failure ?? this.failure,
    fieldErrors: fieldErrors ?? this.fieldErrors,
    notice: clearNotice ? null : notice ?? this.notice,
    draft: draft ?? this.draft,
    attemptsRemaining: clearAttemptsRemaining
        ? null
        : attemptsRemaining ?? this.attemptsRemaining,
    codeResetCounter: codeResetCounter ?? this.codeResetCounter,
    formResetCounter: formResetCounter ?? this.formResetCounter,
  );
}
