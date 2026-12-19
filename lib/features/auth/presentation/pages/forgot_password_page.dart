import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/providers/language.dart';
import '../../../../shared/widgets/frost.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_dialog.dart';
import '../../../../shared/widgets/glass/glass_field.dart';
import '../../application/controllers/auth_flow_controller.dart';
import '../../application/controllers/otp_countdown_controller.dart';
import '../../application/services/auth_deep_link_guard.dart';
import '../../domain/entities/auth_flow_state.dart';
import '../utils/auth_messages.dart';
import '../widgets/auth_panel.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/otp_pin_field.dart';
import '../widgets/phone_field.dart';

class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  final _phoneFocus = FocusNode();
  final _otpFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final flow = ref.read(authFlowControllerProvider);
      if (flow.mode != AuthFlowMode.resetPassword) {
        ref.read(authFlowControllerProvider.notifier).startReset();
      }
    });
  }

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    _password.dispose();
    _confirm.dispose();
    _phoneFocus.dispose();
    _otpFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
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
    if (flow.phoneInput.isEmpty) {
      _phone.clear();
    } else if (_phone.text != flow.phoneInput) {
      _phone.text = flow.phoneInput;
      _phone.selection = TextSelection.collapsed(
        offset: flow.phoneInput.length,
      );
    }
  }

  String _route(String path, {String? next, String? reason}) => Uri(
    path: path,
    queryParameters: {'next': ?next, 'reason': ?reason},
  ).toString();

  Future<void> _handleBack() async {
    final flow = ref.read(authFlowControllerProvider);
    final step = flow.mode == AuthFlowMode.resetPassword
        ? flow.resetStep
        : ResetStep.phone;
    final notifier = ref.read(authFlowControllerProvider.notifier);
    if (step == ResetStep.otp) {
      notifier.changePhone();
      return;
    }
    if (step == ResetStep.newPassword) {
      final confirmed = await showGlassDialog(
        context: context,
        title: context.tr('Start over?', 'အစမှ ပြန်စမည်လား။'),
        message: context.tr(
          'Changing your password requires a new verification code.',
          'စကားဝှက်ပြောင်းရန် အတည်ပြုကုဒ်အသစ် လိုအပ်ပါသည်။',
        ),
        confirmLabel: context.tr('Start over', 'အစမှ ပြန်စရန်'),
        cancelLabel: context.tr('Cancel', 'မလုပ်တော့ပါ'),
      );
      if (confirmed && mounted) {
        notifier.reset();
        context.go('/login');
      }
      return;
    }
    if (!mounted) return;
    if (step == ResetStep.done) {
      context.go('/login');
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/login');
    }
  }

  Future<void> _sendOtp() async {
    await ref
        .read(authFlowControllerProvider.notifier)
        .sendOtp(phoneInput: _phone.text);
    if (!mounted) return;
    if (ref.read(authFlowControllerProvider).fieldErrors.containsKey('phone')) {
      _focusSoon(_phoneFocus);
    }
  }

  Future<void> _verify() async {
    if (ref.read(authFlowControllerProvider).otpBlocked) return;
    await ref.read(authFlowControllerProvider.notifier).verifyOtp(_otp.text);
    if (!mounted) return;
    if (ref.read(authFlowControllerProvider).fieldErrors.containsKey('code')) {
      _focusSoon(_otpFocus);
    }
  }

  Future<void> _resend() async {
    await ref.read(authFlowControllerProvider.notifier).resendOtp();
  }

  Future<void> _submitReset() async {
    final ok = await ref
        .read(authFlowControllerProvider.notifier)
        .submitResetPassword(
          password: _password.text,
          passwordConfirmation: _confirm.text,
        );
    if (!mounted) return;
    if (!ok) {
      final flow = ref.read(authFlowControllerProvider);
      if (flow.failure?.code == 'TOKEN_INVALID') {
        _password.clear();
        _confirm.clear();
      }
      final errors = flow.fieldErrors;
      if (errors.containsKey('password')) {
        _focusSoon(_passwordFocus);
      } else if (errors.containsKey('password_confirmation')) {
        _focusSoon(_confirmFocus);
      }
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
          .tr('Try again in :time.', ':time ကြာပြီးနောက် ထပ်မံကြိုးစားပါ။')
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
    ref.listen<ResetStep>(
      authFlowControllerProvider.select((state) => state.resetStep),
      (previous, next) {
        if (previous == next) return;
        if (next == ResetStep.otp) {
          _focusSoon(_otpFocus);
        } else if (next == ResetStep.newPassword) {
          _focusSoon(_passwordFocus);
        }
      },
    );
    ref.listen<Map<String, List<String>>>(
      authFlowControllerProvider.select((state) => state.fieldErrors),
      (previous, next) {
        if (next.isEmpty) return;
        if (next.containsKey('code')) {
          _focusSoon(_otpFocus);
        } else if (next.containsKey('password')) {
          _focusSoon(_passwordFocus);
        } else if (next.containsKey('password_confirmation')) {
          _focusSoon(_confirmFocus);
        }
      },
    );
    ref.listen<String?>(
      authFlowControllerProvider.select((state) => state.failure?.code),
      (previous, next) {
        if (next == 'TOKEN_INVALID') {
          _password.clear();
          _confirm.clear();
        }
      },
    );
    ref.watch(languageProvider);
    final flow = ref.watch(authFlowControllerProvider);
    final countdown = ref.watch(otpCountdownProvider);
    final route = GoRouterState.of(context);
    final next = safeNext(route.uri.queryParameters['next']);
    final step = flow.mode == AuthFlowMode.resetPassword
        ? flow.resetStep
        : ResetStep.phone;
    final flowNotifier = ref.read(authFlowControllerProvider.notifier);

    final content = switch (step) {
      ResetStep.phone => _buildPhoneStep(
        context,
        flow,
        countdown,
        next,
        flowNotifier,
      ),
      ResetStep.otp => _buildOtpStep(context, flow, countdown, flowNotifier),
      ResetStep.newPassword => _buildNewPasswordStep(
        context,
        flow,
        countdown,
        flowNotifier,
      ),
      ResetStep.done => _buildDoneStep(context, flowNotifier, next),
    };

    return PopScope(
      canPop: step == ResetStep.phone,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: AuthScaffold(onBack: _handleBack, child: AuthPanel(child: content)),
    );
  }

  Widget _buildPhoneStep(
    BuildContext context,
    AuthFlowState flow,
    OtpCountdownState countdown,
    String? next,
    AuthFlowController flowNotifier,
  ) {
    final failure = flow.failure;
    final cooldownActive =
        (failure?.code == 'OTP_COOLDOWN' ||
            failure?.code == 'RATE_LIMITED') &&
        countdown.resendRemaining > 0;
    final banner = _failureBannerText(
      context,
      flow,
      countdown,
      renderedFields: const {'phone'},
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthProgressBar(
          currentStep: 1,
          semanticLabel: context.tr(
            'Password reset progress',
            'စကားဝှက်ပြန်သတ်မှတ်ခြင်း အဆင့်များ',
          ),
        ),
        AuthHeading(
          title: context.tr('Reset password', 'စကားဝှက် ပြန်သတ်မှတ်ရန်'),
          subtitle: context.tr(
            'Enter the mobile number linked to your account.',
            'အကောင့်ဖွင့်ထားတဲ့ ဖုန်းနံပါတ် ထည့်ပါ။',
          ),
        ),
        PhoneField(
          controller: _phone,
          focusNode: _phoneFocus,
          errorText: flow.fieldErrors['phone']?.first,
          enabled: !flow.submitting,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onChanged: flowNotifier.setPhoneInput,
          onSubmitted: (_) => _sendOtp(),
        ),
        if (banner != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: GlassBanner(message: banner, tone: GlassBannerTone.error),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 6),
          child: GlassPrimaryButton(
            label: context.tr('Get code', 'ကုဒ်ရယူရန်'),
            loading: flow.submitting,
            onPressed:
                flow.submitting || cooldownActive || flow.dailyLimitReached
                ? null
                : _sendOtp,
          ),
        ),
        AuthSwitchRow(
          prompt: context.tr(
            'Remembered your password?',
            'စကားဝှက် ပြန်သတိရပါသလား',
          ),
          actionLabel: context.tr('Sign in', 'အကောင့်ဝင်ရန်'),
          onAction: flow.submitting
              ? () {}
              : () => context.go(_route('/login', next: next)),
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
    final phone = flow.normalizedPhone ?? flow.phoneInput;
    final banner = _failureBannerText(
      context,
      flow,
      countdown,
      renderedFields: const {'code'},
    );
    final expiryText = context
        .tr('Code expires in :time', 'ကုဒ်သက်တမ်း :time ကျန်သည်')
        .replaceAll(':time', formatCountdown(countdown.expiresRemaining));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthProgressBar(
          currentStep: 2,
          semanticLabel: context.tr(
            'Password reset progress',
            'စကားဝှက်ပြန်သတ်မှတ်ခြင်း အဆင့်များ',
          ),
        ),
        AuthHeading(
          title: context.tr('Verify your number', 'ကုဒ်အတည်ပြုရန်'),
          subtitle: context
              .tr(
                'If :phone has an account, we sent a code to it. Enter the code below.',
                ':phone ဖြင့် အကောင့်ရှိပါက ကုဒ်ပို့ထားပါသည်။ အောက်တွင် ကုဒ်ထည့်ပါ။',
              )
              .replaceAll(':phone', phone),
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
            label: context.tr('Verify code', 'ကုဒ်အတည်ပြုရန်'),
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
                label: context.tr('Change number', 'ဖုန်းနံပါတ် ပြင်ရန်'),
                onPressed: flow.submitting || flow.resending
                    ? null
                    : flowNotifier.changePhone,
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
                    context.tr('Sending…', 'ပို့နေသည်…'),
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              )
            else if (flow.dailyLimitReached)
              GlassTextButton(
                label: context.tr('Resend code', 'ကုဒ်ပြန်ပို့ရန်'),
                onPressed: null,
              )
            else if (countdown.resendRemaining > 0)
              GlassTextButton(
                label: context
                    .tr(
                      'Resend in :seconds s',
                      ':seconds စက္ကန့်အကြာ ပြန်ပို့ရန်',
                    )
                    .replaceAll(':seconds', '${countdown.resendRemaining}'),
                onPressed: null,
              )
            else
              GlassTextButton(
                label: context.tr('Resend code', 'ကုဒ်ပြန်ပို့ရန်'),
                onPressed: flow.submitting ? null : _resend,
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildNewPasswordStep(
    BuildContext context,
    AuthFlowState flow,
    OtpCountdownState countdown,
    AuthFlowController flowNotifier,
  ) {
    final errors = flow.fieldErrors;
    final failure = flow.failure;
    final banner = _failureBannerText(
      context,
      flow,
      countdown,
      renderedFields: const {'password', 'password_confirmation'},
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthProgressBar(
          currentStep: 3,
          semanticLabel: context.tr(
            'Password reset progress',
            'စကားဝှက်ပြန်သတ်မှတ်ခြင်း အဆင့်များ',
          ),
        ),
        AuthHeading(
          title: context.tr('New password', 'စကားဝှက်အသစ်'),
          subtitle: context.tr(
            'Choose a new password. You will be logged out on all devices.',
            'စကားဝှက်အသစ် ရွေးပါ။ အခြားစက်များအားလုံးမှ ထွက်သွားပါမည်။',
          ),
        ),
        GlassPasswordField(
          label: context.tr('New password', 'စကားဝှက်အသစ်'),
          visibilityKey: 'reset_password',
          controller: _password,
          focusNode: _passwordFocus,
          helperText: context.tr(
            'At least 8 characters.',
            'အနည်းဆုံး ၈ လုံး။',
          ),
          autofillHints: const [AutofillHints.newPassword],
          enabled: !flow.submitting,
          errorText: errors['password']?.first,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _confirmFocus.requestFocus(),
        ),
        GlassPasswordField(
          label: context.tr('Confirm password', 'စကားဝှက် ထပ်ထည့်ပါ'),
          visibilityKey: 'reset_confirm',
          controller: _confirm,
          focusNode: _confirmFocus,
          autofillHints: const [AutofillHints.newPassword],
          enabled: !flow.submitting,
          errorText: errors['password_confirmation']?.first,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submitReset(),
        ),
        if (banner != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: GlassBanner(message: banner, tone: GlassBannerTone.error),
          ),
        if (failure?.code == 'TOKEN_INVALID')
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: GlassSecondaryButton(
              label: context.tr('Start again', 'အစမှ ပြန်စရန်'),
              onPressed: flowNotifier.startAgain,
              minHeight: 46,
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 6),
          child: GlassPrimaryButton(
            label: context.tr('Save password', 'သိမ်းမည်'),
            loading: flow.submitting,
            onPressed: flow.submitting ? null : _submitReset,
          ),
        ),
      ],
    );
  }

  Widget _buildDoneStep(
    BuildContext context,
    AuthFlowController flowNotifier,
    String? next,
  ) {
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Frost(
            radius: 18,
            blur: 18,
            rim: palette.authAccent.withValues(alpha: 0.28).toARGB32(),
            colors: [
              palette.authAccent.withValues(alpha: 0.16),
              palette.authAccent.withValues(alpha: 0.08),
            ],
            shadow: false,
            child: SizedBox(
              width: 52,
              height: 52,
              child: Center(
                child: Icon(
                  LucideIcons.check,
                  size: 28,
                  color: palette.authAccent,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        AuthHeading(
          title: context.tr('Password changed', 'စကားဝှက် ပြောင်းလဲပြီးပါပြီ'),
          subtitle: context.tr(
            'Your password has been changed. Please log in again on all devices.',
            'စကားဝှက်ပြောင်းလဲပြီးပါပြီ။ စက်အားလုံးတွင် ပြန်လည်ဝင်ရောက်ပါ။',
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: GlassPrimaryButton(
            label: context.tr('Sign in', 'အကောင့်ဝင်ရန်'),
            onPressed: () {
              flowNotifier.reset();
              context.go(
                _route('/login', next: next, reason: 'password_changed'),
              );
            },
          ),
        ),
      ],
    );
  }
}
