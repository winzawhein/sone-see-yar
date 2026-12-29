import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/services/session.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/providers/language.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_dialog.dart';
import '../../../../shared/widgets/glass/glass_field.dart';
import '../../../pages/domain/entities/static_page.dart';
import '../../../system/application/controllers/system_controller.dart';
import '../../application/controllers/auth_flow_controller.dart';
import '../../application/controllers/google_auth_controller.dart';
import '../../application/controllers/otp_countdown_controller.dart';
import '../../application/services/auth_deep_link_guard.dart';
import '../../domain/entities/auth_flow_state.dart';
import '../../domain/entities/auth_method.dart';
import '../../domain/entities/register_input.dart';
import '../utils/auth_messages.dart';
import '../utils/auth_methods.dart';
import '../widgets/account_type_selector.dart';
import '../widgets/auth_method_selector.dart';
import '../widgets/auth_panel.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/business_shop_fields.dart';
import '../widgets/email_field.dart';
import '../widgets/google_auth_button.dart';
import '../widgets/otp_pin_field.dart';
import '../widgets/phone_field.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _address = TextEditingController();
  final _openingHours = TextEditingController();
  final _description = TextEditingController();

  final _emailFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _otpFocus = FocusNode();
  final _nameFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();
  final _addressFocus = FocusNode();
  final _openingHoursFocus = FocusNode();
  final _descriptionFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final flow = ref.read(authFlowControllerProvider);
      if (flow.mode != AuthFlowMode.register) {
        final config = ref.read(authenticationConfigProvider);
        ref
            .read(authFlowControllerProvider.notifier)
            .startRegister(
              method: effectiveAuthMethod(config, AuthMethod.email),
            );
      }
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    _otp.dispose();
    _name.dispose();
    _password.dispose();
    _confirm.dispose();
    _address.dispose();
    _openingHours.dispose();
    _description.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    _otpFocus.dispose();
    _nameFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    _addressFocus.dispose();
    _openingHoursFocus.dispose();
    _descriptionFocus.dispose();
    super.dispose();
  }

  void _focusSoon(FocusNode node) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && node.canRequestFocus) node.requestFocus();
    });
  }

  void _syncFromFlow() {
    final flow = ref.read(authFlowControllerProvider);
    _otp.clear();
    _password.clear();
    _confirm.clear();
    void sync(TextEditingController controller, String value) {
      if (value.isEmpty) {
        controller.clear();
      } else if (controller.text != value) {
        controller.text = value;
        controller.selection = TextSelection.collapsed(offset: value.length);
      }
    }

    sync(_email, flow.emailInput);
    sync(_phone, flow.phoneInput);
    sync(_name, flow.draft.name);
    sync(_address, flow.draft.address);
    sync(_openingHours, flow.draft.openingHours);
    sync(_description, flow.draft.description);
  }

  String _route(String path, String? next) => Uri(
    path: path,
    queryParameters: next == null ? null : {'next': next},
  ).toString();

  Future<void> _handleBack() async {
    final flow = ref.read(authFlowControllerProvider);
    final step = flow.mode == AuthFlowMode.register
        ? flow.registerStep
        : RegisterStep.identifier;
    final notifier = ref.read(authFlowControllerProvider.notifier);
    if (step == RegisterStep.otp) {
      notifier.changeIdentifier();
      return;
    }
    if (step == RegisterStep.details) {
      final confirmed = await showGlassDialog(
        context: context,
        title: context.tr(
          'Start registration again?',
          'အကောင့်ဖွင့်ခြင်းကို အစမှ ပြန်စမည်လား။',
        ),
        message: flow.isEmail
            ? context.tr(
                'Changing your email requires a new verification code.',
                'အီးမေးလ်ပြောင်းရန် အတည်ပြုကုဒ်အသစ် လိုအပ်ပါသည်။',
                '更换邮箱需要新的验证码。',
              )
            : context.tr(
                'Changing your number requires a new verification code.',
                'ဖုန်းနံပါတ်ပြောင်းရန် အတည်ပြုကုဒ်အသစ် လိုအပ်ပါသည်။',
                '更换号码需要新的验证码。',
              ),
        confirmLabel: context.tr('Start again', 'အစမှ ပြန်စရန်', '重新开始'),
        cancelLabel: context.tr('Cancel', 'မလုပ်တော့ပါ', '取消'),
      );
      if (confirmed && mounted) notifier.startAgain();
      return;
    }
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  Future<void> _sendOtp() async {
    final config = ref.read(authenticationConfigProvider);
    final flow = ref.read(authFlowControllerProvider);
    final method = effectiveAuthMethod(config, flow.method);
    ref.read(googleAuthControllerProvider.notifier).clear();
    await ref
        .read(authFlowControllerProvider.notifier)
        .sendOtp(
          method: method,
          emailInput: _email.text,
          phoneInput: _phone.text,
        );
    if (!mounted) return;
    final next = ref.read(authFlowControllerProvider);
    if (next.fieldErrors.containsKey('email')) {
      _focusSoon(_emailFocus);
    } else if (next.fieldErrors.containsKey('phone')) {
      _focusSoon(_phoneFocus);
    }
  }

  Future<void> _verify() async {
    if (ref.read(authFlowControllerProvider).otpBlocked) return;
    await ref.read(authFlowControllerProvider.notifier).verifyOtp(_otp.text);
    if (!mounted) return;
    final flow = ref.read(authFlowControllerProvider);
    if (flow.fieldErrors.containsKey('code')) _focusSoon(_otpFocus);
  }

  Future<void> _resend() async {
    await ref.read(authFlowControllerProvider.notifier).resendOtp();
  }

  Future<void> _submitGoogle() async {
    final next = safeNext(
      GoRouterState.of(context).uri.queryParameters['next'],
    );
    final ok = await ref.read(googleAuthControllerProvider.notifier).signIn();
    if (!mounted) return;
    if (ok) context.go(next ?? '/home');
  }

  Future<void> _submitRegistration() async {
    final next = safeNext(
      GoRouterState.of(context).uri.queryParameters['next'],
    );
    ref.read(googleAuthControllerProvider.notifier).clear();
    final flow = ref.read(authFlowControllerProvider);
    final outcome = await ref
        .read(authFlowControllerProvider.notifier)
        .submitRegistration(
          name: _name.text,
          password: _password.text,
          passwordConfirmation: _confirm.text,
          accountType: flow.draft.accountType,
          address: _address.text,
          township: flow.draft.township,
          openingHours: _openingHours.text,
          description: _description.text,
        );
    if (!mounted) return;
    if (outcome != null) {
      final messenger = ScaffoldMessenger.of(context);
      final hold = ref.read(authTransitionHoldProvider.notifier);
      if (outcome.notice != null) {
        messenger.showSnackBar(SnackBar(content: Text(outcome.notice!)));
      }
      context.go(next ?? '/home');
      hold.release();
      return;
    }
    final errors = ref.read(authFlowControllerProvider).fieldErrors;
    if (errors.containsKey('email')) {
      _focusSoon(_emailFocus);
    } else if (errors.containsKey('phone')) {
      _focusSoon(_phoneFocus);
    } else if (errors.containsKey('name')) {
      _focusSoon(_nameFocus);
    } else if (errors.containsKey('password') ||
        errors.containsKey('password_confirmation')) {
      _focusSoon(_passwordFocus);
    } else if (errors.containsKey('address')) {
      _focusSoon(_addressFocus);
    } else if (errors.containsKey('opening_hours')) {
      _focusSoon(_openingHoursFocus);
    } else if (errors.containsKey('description')) {
      _focusSoon(_descriptionFocus);
    }
  }

  String? _failureBannerText(
    BuildContext context,
    AuthFlowState flow,
    OtpCountdownState countdown, {
    required Set<String> renderedFields,
  }) {
    final failure = flow.failure;
    if (failure == null) return null;
    final code = failure.code;
    if ((code == 'PHONE_ALREADY_REGISTERED' ||
            code == 'EMAIL_ALREADY_REGISTERED') &&
        renderedFields.contains(flow.identifierField)) {
      return null;
    }
    if (code == 'OTP_INVALID' || code == 'OTP_EXPIRED') return null;
    if (code == 'VALIDATION_ERROR' &&
        flow.fieldErrors.isNotEmpty &&
        flow.fieldErrors.keys.every(renderedFields.contains)) {
      return null;
    }
    if (code == 'OTP_TOO_MANY_ATTEMPTS') {
      return failure.message ?? localAuthError(context, 'otp_too_many');
    }
    if (code == 'TOKEN_INVALID') {
      return failure.message ?? localAuthError(context, 'token_invalid');
    }
    var message = authFailureMessage(context, failure);
    final remaining = code == 'RATE_LIMITED' && countdown.verifyRemaining > 0
        ? countdown.verifyRemaining
        : countdown.resendRemaining;
    if ((code == 'OTP_COOLDOWN' || code == 'RATE_LIMITED') && remaining > 0) {
      final suffix = context
          .tr(
            'Try again in :time.',
            ':time ကြာပြီးနောက် ထပ်မံကြိုးစားပါ။',
            '请在 :time 后重试。',
          )
          .replaceAll(':time', formatCountdown(remaining));
      message = '$message $suffix';
    }
    return message;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(
      authFlowControllerProvider.select((state) => state.codeResetCounter),
      (previous, next) {
        if (previous != next) _otp.clear();
      },
    );
    ref.listen<int>(
      authFlowControllerProvider.select((state) => state.formResetCounter),
      (previous, next) {
        if (previous != next) _syncFromFlow();
      },
    );
    ref.listen<RegisterStep>(
      authFlowControllerProvider.select((state) => state.registerStep),
      (previous, next) {
        if (previous == next) return;
        if (next == RegisterStep.otp) {
          _focusSoon(_otpFocus);
        } else if (next == RegisterStep.details) {
          _focusSoon(_nameFocus);
        }
      },
    );
    ref.listen<Map<String, List<String>>>(
      authFlowControllerProvider.select((state) => state.fieldErrors),
      (previous, next) {
        if (next.isEmpty) return;
        if (next.containsKey('code')) {
          _focusSoon(_otpFocus);
        } else if (next.containsKey('email')) {
          _focusSoon(_emailFocus);
        } else if (next.containsKey('phone')) {
          _focusSoon(_phoneFocus);
        } else if (next.containsKey('name')) {
          _focusSoon(_nameFocus);
        } else if (next.containsKey('password') ||
            next.containsKey('password_confirmation')) {
          _focusSoon(_passwordFocus);
        }
      },
    );
    ref.watch(languageProvider);
    final config = ref.watch(authenticationConfigProvider);
    final availableMethods = enabledAuthMethods(config);
    final flow = ref.watch(authFlowControllerProvider);
    final countdown = ref.watch(otpCountdownProvider);
    final googleState = ref.watch(googleAuthControllerProvider);
    if (flow.mode == AuthFlowMode.register &&
        flow.registerStep == RegisterStep.identifier &&
        availableMethods.isNotEmpty) {
      final desired = effectiveAuthMethod(config, flow.method);
      if (desired != flow.method) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final current = ref.read(authFlowControllerProvider);
          if (current.mode == AuthFlowMode.register &&
              current.registerStep == RegisterStep.identifier) {
            ref.read(authFlowControllerProvider.notifier).setMethod(desired);
          }
        });
      }
    }
    final route = GoRouterState.of(context);
    final next = safeNext(route.uri.queryParameters['next']);
    final step = flow.mode == AuthFlowMode.register
        ? flow.registerStep
        : RegisterStep.identifier;
    final flowNotifier = ref.read(authFlowControllerProvider.notifier);

    final content = switch (step) {
      RegisterStep.identifier => _buildIdentifierStep(
        context,
        flow,
        countdown,
        next,
        flowNotifier,
        config,
        availableMethods,
        googleState,
      ),
      RegisterStep.otp => _buildOtpStep(context, flow, countdown, flowNotifier),
      RegisterStep.details => _buildDetailsStep(
        context,
        flow,
        countdown,
        next,
        flowNotifier,
      ),
    };

    return PopScope(
      canPop: step == RegisterStep.identifier,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: AuthScaffold(
        onBack: _handleBack,
        child: AuthPanel(child: content),
      ),
    );
  }

  Widget _buildIdentifierStep(
    BuildContext context,
    AuthFlowState flow,
    OtpCountdownState countdown,
    String? next,
    AuthFlowController flowNotifier,
    AuthenticationConfig config,
    List<AuthMethod> availableMethods,
    GoogleAuthState googleState,
  ) {
    final failure = flow.failure;
    final method = effectiveAuthMethod(config, flow.method);
    final isEmail = method == AuthMethod.email;
    final cooldownActive =
        (failure?.code == 'OTP_COOLDOWN' || failure?.code == 'RATE_LIMITED') &&
        countdown.resendRemaining > 0;
    final banner = _failureBannerText(
      context,
      flow,
      countdown,
      renderedFields: {isEmail ? 'email' : 'phone'},
    );
    final googleBanner = googleState.failure == null
        ? null
        : authFailureMessage(context, googleState.failure!);
    final alreadyRegisteredCode = isEmail
        ? 'EMAIL_ALREADY_REGISTERED'
        : 'PHONE_ALREADY_REGISTERED';
    final busy = flow.submitting || googleState.submitting;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthProgressBar(
          currentStep: 1,
          semanticLabel: context.tr(
            'Registration progress',
            'မှတ်ပုံတင်ခြင်း အဆင့်များ',
            '注册进度',
          ),
        ),
        AuthHeading(
          title: context.tr('Create account', 'အကောင့်ဖွင့်ရန်', '创建账户'),
          subtitle: context.tr(
            'Set up your marketplace profile.',
            'ဝယ်ရောင်းဖို့ အကောင့်ဖွင့်ပါ။',
            '完善您的个人资料。',
          ),
        ),
        if (availableMethods.isEmpty && !config.hasAnyMethod)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassBanner(
              message: context.tr(
                'No sign-in methods are available right now. Please try again later.',
                'လက်ရှိတွင် အကောင့်ဝင်နည်း မရနိုင်ပါ။ ခဏအကြာတွင် ပြန်စမ်းပါ။',
                '当前没有可用的登录方式，请稍后重试。',
              ),
              tone: GlassBannerTone.error,
            ),
          )
        else if (availableMethods.isEmpty && config.googleEnabled)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              context.tr(
                'Continue with Google to create your account.',
                'အကောင့်ဖွင့်ရန် Google ဖြင့် ဆက်လုပ်ပါ။',
                '使用 Google 继续创建账户。',
              ),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        if (availableMethods.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: AuthMethodSelector(
              methods: availableMethods,
              value: method,
              enabled: !busy,
              onChanged: (nextMethod) {
                ref.read(googleAuthControllerProvider.notifier).clear();
                flowNotifier.setMethod(nextMethod);
              },
            ),
          ),
        if (availableMethods.isNotEmpty) ...[
          if (isEmail)
            EmailField(
              controller: _email,
              focusNode: _emailFocus,
              errorText: flow.fieldErrors['email']?.first,
              helperText: context.tr(
                'We will send a 6-digit code to your email. It expires in 10 minutes.',
                'အီးမေးလ်သို့ ကုဒ် ၆ လုံး ပို့ပါမည်။ ၁၀ မိနစ်အတွင်း သက်တမ်းကုန်ပါမည်။',
                '我们将向您的邮箱发送 6 位验证码，10 分钟内有效。',
              ),
              enabled: !busy,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onChanged: flowNotifier.setEmailInput,
              onSubmitted: (_) => _sendOtp(),
            )
          else
            PhoneField(
              controller: _phone,
              focusNode: _phoneFocus,
              errorText: flow.fieldErrors['phone']?.first,
              helperText: context.tr(
                'We will send a verification code by SMS.',
                'အတည်ပြုကုဒ်ကို SMS ဖြင့် ပို့ပါမည်။',
                '我们将通过短信发送验证码。',
              ),
              enabled: !busy,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onChanged: flowNotifier.setPhoneInput,
              onSubmitted: (_) => _sendOtp(),
            ),
          if (failure?.code == alreadyRegisteredCode)
            Align(
              alignment: Alignment.centerLeft,
              child: GlassTextButton(
                label: context.tr('Sign in instead', 'အကောင့်ဝင်ရန်', '去登录'),
                onPressed: () => context.go(_route('/login', next)),
              ),
            ),
        ],
        if (banner != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: GlassBanner(message: banner, tone: GlassBannerTone.error),
          ),
        if (googleBanner != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: GlassBanner(
              message: googleBanner,
              tone: GlassBannerTone.error,
            ),
          ),
        if (availableMethods.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 6),
            child: GlassPrimaryButton(
              label: context.tr('Send code', 'ကုဒ်ရယူရန်', '发送验证码'),
              loading: flow.submitting,
              onPressed: busy || cooldownActive || flow.dailyLimitReached
                  ? null
                  : _sendOtp,
            ),
          ),
          if (failure?.code == 'OTP_DAILY_LIMIT')
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 4),
              child: Text(
                isEmail
                    ? context.tr(
                        'Change the email address to request a new code.',
                        'ကုဒ်အသစ်ရယူရန် အီးမေးလ်ကို ပြောင်းပါ။',
                        '请更换邮箱以获取新的验证码。',
                      )
                    : context.tr(
                        'Change the mobile number to request a new code.',
                        'ကုဒ်အသစ်ရယူရန် ဖုန်းနံပါတ် ပြောင်းပါ။',
                        '请更换手机号以获取新的验证码。',
                      ),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12.5,
                ),
              ),
            ),
        ],
        if (config.googleEnabled) ...[
          if (availableMethods.isNotEmpty) const AuthOrDivider(),
          GoogleAuthButton(
            loading: googleState.submitting,
            onPressed: busy ? null : _submitGoogle,
          ),
        ],
        if (config.hasAnyMethod || availableMethods.isNotEmpty)
          AuthSwitchRow(
            prompt: context.tr(
              'Already registered?',
              'အကောင့်ရှိပြီးသားလား',
              '已注册？',
            ),
            actionLabel: context.tr('Sign in', 'အကောင့်ဝင်ရန်', '登录'),
            onAction: busy ? () {} : () => context.go(_route('/login', next)),
          ),
      ],
    );
  }

  Widget _buildOtpStep(
    BuildContext context,
    AuthFlowState flow,
    OtpCountdownState countdown,
    AuthFlowController flowNotifier,
  ) {
    final isEmail = flow.isEmail;
    final target = flow.normalizedIdentifier ?? flow.identifierInput;
    final banner = _failureBannerText(
      context,
      flow,
      countdown,
      renderedFields: const {'code'},
    );
    final expiryText = context
        .tr(
          'Code expires in :time',
          'ကုဒ်သက်တမ်း :time ကျန်သည်',
          '验证码将在 :time 后失效',
        )
        .replaceAll(':time', formatCountdown(countdown.expiresRemaining));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthProgressBar(
          currentStep: 2,
          semanticLabel: context.tr(
            'Registration progress',
            'မှတ်ပုံတင်ခြင်း အဆင့်များ',
            '注册进度',
          ),
        ),
        AuthHeading(
          title: isEmail
              ? context.tr('Verify your email', 'အီးမေးလ် အတည်ပြုရန်', '验证邮箱')
              : context.tr('Verify your number', 'ကုဒ်အတည်ပြုရန်', '验证手机号'),
          subtitle: isEmail
              ? context
                    .tr(
                      'Enter the 6-digit code we sent to :email.',
                      'အီးမေးလ် :email သို့ ပို့ထားသော ကုဒ် ၆ လုံးကို ထည့်ပါ။',
                      '请输入发送至 :email 的 6 位验证码。',
                    )
                    .replaceAll(':email', target)
              : context
                    .tr(
                      'Enter the code we sent to :phone.',
                      ':phone သို့ ပို့ထားသော ကုဒ်ကို ထည့်ပါ။',
                      '请输入发送至 :phone 的验证码。',
                    )
                    .replaceAll(':phone', target),
        ),
        if (flow.notice != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: GlassBanner(
              message: flow.notice!,
              tone: GlassBannerTone.success,
            ),
          ),
        OtpPinField(
          controller: _otp,
          focusNode: _otpFocus,
          errorText: flow.fieldErrors['code']?.first,
          helperText: expiryText,
          enabled: !flow.submitting,
          onSubmitted: (_) => _verify(),
        ),
        if (banner != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: GlassBanner(message: banner, tone: GlassBannerTone.error),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 4),
          child: GlassPrimaryButton(
            label: context.tr('Verify code', 'ကုဒ်အတည်ပြုရန်', '验证'),
            loading: flow.submitting,
            onPressed:
                flow.submitting || flow.otpBlocked || !countdown.canVerify
                ? null
                : _verify,
          ),
        ),
        Row(
          children: [
            Flexible(
              child: GlassTextButton(
                label: isEmail
                    ? context.tr('Change email', 'အီးမေးလ် ပြောင်းရန်', '更换邮箱')
                    : context.tr(
                        'Change number',
                        'ဖုန်းနံပါတ် ပြင်ရန်',
                        '更换号码',
                      ),
                onPressed: flow.submitting || flow.resending
                    ? null
                    : flowNotifier.changeIdentifier,
              ),
            ),
            const SizedBox(width: 8),
            const Spacer(),
            if (flow.resending)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox.square(
                    dimension: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    context.tr('Sending…', 'ပို့နေသည်…', '发送中…'),
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              )
            else if (flow.dailyLimitReached)
              GlassTextButton(
                label: context.tr('Resend code', 'ကုဒ်ပြန်ပို့ရန်', '重新发送'),
                onPressed: null,
              )
            else if (countdown.resendRemaining > 0)
              GlassTextButton(
                label: context
                    .tr(
                      'Resend in :seconds s',
                      ':seconds စက္ကန့်အကြာ ပြန်ပို့ရန်',
                      ':seconds 秒后重发',
                    )
                    .replaceAll(':seconds', '${countdown.resendRemaining}'),
                onPressed: null,
              )
            else
              GlassTextButton(
                label: context.tr('Resend code', 'ကုဒ်ပြန်ပို့ရန်', '重新发送'),
                onPressed: flow.submitting ? null : _resend,
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailsStep(
    BuildContext context,
    AuthFlowState flow,
    OtpCountdownState countdown,
    String? next,
    AuthFlowController flowNotifier,
  ) {
    final draft = flow.draft;
    final errors = flow.fieldErrors;
    final business = draft.accountType == AccountTypes.business;
    final banner = _failureBannerText(
      context,
      flow,
      countdown,
      renderedFields: const {
        'name',
        'password',
        'password_confirmation',
        'account_type',
        'address',
        'opening_hours',
        'description',
      },
    );
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthProgressBar(
          currentStep: 3,
          semanticLabel: context.tr(
            'Registration progress',
            'မှတ်ပုံတင်ခြင်း အဆင့်များ',
            '注册进度',
          ),
        ),
        AuthHeading(
          title: context.tr('Create account', 'အကောင့်ဖွင့်ရန်', '创建账户'),
          subtitle: context.tr(
            'Almost done. Tell us your name and choose a password.',
            'နောက်ဆုံးအဆင့်အနေနဲ့ အမည်နှင့် စကားဝှက် ထည့်ပါ။',
            '即将完成，请填写姓名并设置密码。',
          ),
        ),
        if (countdown.tokenRemaining > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              context
                  .tr(
                    'Complete within :time.',
                    ':time အတွင်း ပြီးအောင်လုပ်ပါ။',
                    '请在 :time 内完成。',
                  )
                  .replaceAll(
                    ':time',
                    formatCountdown(countdown.tokenRemaining),
                  ),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12.5,
              ),
            ),
          ),
        AccountTypeSelector(
          value: draft.accountType,
          onChanged: flowNotifier.setAccountType,
          errorText: errors['account_type']?.first,
        ),
        GlassField(
          label: business
              ? context.tr('Business name', 'လုပ်ငန်းအမည်', '商家名称')
              : context.tr('Name', 'အမည်', '姓名'),
          controller: _name,
          focusNode: _nameFocus,
          hintText: business ? 'Golden Mobile Shop' : 'Ko Aung',
          leadingIcon: business ? LucideIcons.store : LucideIcons.user,
          maxLength: 100,
          autofillHints: [
            business ? AutofillHints.organizationName : AutofillHints.name,
          ],
          textCapitalization: TextCapitalization.words,
          enabled: !flow.submitting,
          onChanged: flowNotifier.setDraftName,
          errorText: errors['name']?.first,
        ),
        GlassPasswordField(
          label: context.tr('Password', 'စကားဝှက်', '密码'),
          visibilityKey: 'register_password',
          controller: _password,
          focusNode: _passwordFocus,
          helperText: context.tr(
            'At least 8 characters.',
            'အနည်းဆုံး ၈ လုံး။',
            '至少 8 个字符。',
          ),
          autofillHints: const [AutofillHints.newPassword],
          enabled: !flow.submitting,
          errorText: errors['password']?.first,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _confirmFocus.requestFocus(),
        ),
        GlassPasswordField(
          label: context.tr('Confirm password', 'စကားဝှက် ထပ်ထည့်ပါ', '确认密码'),
          visibilityKey: 'register_confirm',
          controller: _confirm,
          focusNode: _confirmFocus,
          autofillHints: const [AutofillHints.newPassword],
          enabled: !flow.submitting,
          errorText: errors['password_confirmation']?.first,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submitRegistration(),
        ),
        AnimatedSize(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: ClipRect(
            child: business
                ? BusinessShopFields(
                    addressController: _address,
                    openingHoursController: _openingHours,
                    descriptionController: _description,
                    addressFocus: _addressFocus,
                    openingHoursFocus: _openingHoursFocus,
                    descriptionFocus: _descriptionFocus,
                  )
                : const SizedBox(width: double.infinity),
          ),
        ),
        if (banner != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: GlassBanner(message: banner, tone: GlassBannerTone.error),
          ),
        if (flow.failure?.code == 'TOKEN_INVALID')
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: GlassSecondaryButton(
              label: context.tr('Start again', 'အစမှ ပြန်စရန်', '重新开始'),
              onPressed: flowNotifier.startAgain,
              minHeight: 46,
            ),
          ),
        if (flow.failure?.code ==
            (flow.isEmail
                ? 'EMAIL_ALREADY_REGISTERED'
                : 'PHONE_ALREADY_REGISTERED'))
          Align(
            alignment: Alignment.centerLeft,
            child: GlassTextButton(
              label: context.tr('Sign in', 'အကောင့်ဝင်ရန်', '登录'),
              onPressed: () => context.go(_route('/login', next)),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 6),
          child: GlassPrimaryButton(
            label: context.tr('Create account', 'အကောင့်ဖွင့်ရန်', '创建账户'),
            loading: flow.submitting,
            onPressed: flow.submitting ? null : _submitRegistration,
          ),
        ),
        AuthSwitchRow(
          prompt: context.tr(
            'Already have an account?',
            'အကောင့်ရှိပြီးသားလား',
            '已有账户？',
          ),
          actionLabel: context.tr('Sign in', 'အကောင့်ဝင်ရန်', '登录'),
          onAction: flow.submitting
              ? () {}
              : () => context.go(_route('/login', next)),
        ),
      ],
    );
  }
}
