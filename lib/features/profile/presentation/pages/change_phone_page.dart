import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../auth/application/controllers/current_user_controller.dart';
import '../../../auth/application/controllers/otp_countdown_controller.dart';
import '../../../auth/presentation/utils/auth_messages.dart';
import '../../../auth/presentation/widgets/otp_pin_field.dart';
import '../../../auth/presentation/widgets/phone_field.dart';
import '../../application/controllers/change_phone_controller.dart';
import '../../application/controllers/profile_controller.dart';
import '../utils/profile_copy.dart';
import '../widgets/profile_shell.dart';

class ChangePhonePage extends ConsumerStatefulWidget {
  const ChangePhonePage({super.key});

  @override
  ConsumerState<ChangePhonePage> createState() => _ChangePhonePageState();
}

class _ChangePhonePageState extends ConsumerState<ChangePhonePage> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  final _phoneFocus = FocusNode();
  final _codeFocus = FocusNode();

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    _phoneFocus.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  String _errorText(BuildContext context, String? code) {
    if (code == null) return '';
    return profileErrorText(context, code);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final state = ref.watch(changePhoneControllerProvider);
    final countdown = ref.watch(otpCountdownProvider);
    final currentUser = ref.watch(currentUserProvider).value;
    final controller = ref.read(changePhoneControllerProvider.notifier);
    final busy = state.busy;
    final codeError = state.fieldErrors['code']?.first;
    final phoneError = state.fieldErrors['phone']?.first;
    final failureMessage = state.failure == null
        ? null
        : (state.message ?? authFailureMessage(context, state.failure!));

    Future<void> verify() async {
      final ok = await controller.verifyOtp(_code.text);
      if (!ok || !mounted || !context.mounted) return;
      final message =
          ref.read(changePhoneControllerProvider).message ??
          'Your phone number has been changed.';
      ref.read(profileControllerProvider.notifier).setNotice(message);
      if (context.canPop()) {
        context.pop(true);
      } else if (context.mounted) {
        context.go('/profile/settings');
      }
    }

    return ProfileSubPageScaffold(
      title: context.tr('Change phone number', 'ဖုန်းနံပါတ် ပြောင်းရန်'),
      onBack: () {
        if (state.step == ChangePhoneStep.code) {
          controller.backToPhone();
        } else if (context.canPop()) {
          context.pop();
        } else {
          context.go('/profile/settings');
        }
      },
      child: ProfileContentWidth(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 130),
          child: GlassPanel(
            radius: 24,
            blur: 22,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (currentUser != null) ...[
                  Text(
                    context.tr(
                      'Current number: :phone',
                      'လက်ရှိနံပါတ်- :phone',
                    ).replaceAll(':phone', currentUser.phone),
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                if (state.step == ChangePhoneStep.phone) ...[
                  Text(
                    context.tr(
                      'We will send a verification code to your new number.',
                      'ဖုန်းနံပါတ်အသစ်သို့ အတည်ပြုကုဒ် ပို့ပါမည်။',
                    ),
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  if (failureMessage != null) ...[
                    const SizedBox(height: 10),
                    GlassBanner(
                      tone: GlassBannerTone.error,
                      message: failureMessage,
                    ),
                  ],
                  PhoneField(
                    label: context.tr(
                      'New phone number',
                      'ဖုန်းနံပါတ်အသစ်',
                    ),
                    controller: _phone,
                    focusNode: _phoneFocus,
                    errorText: phoneError == null
                        ? null
                        : _errorText(context, phoneError),
                    helperText: context.tr(
                      'Use a number different from your current phone number.',
                      'လက်ရှိဖုန်းနံပါတ်နှင့် မတူသော နံပါတ်ကို သုံးပါ။',
                    ),
                    enabled: !busy,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    onChanged: controller.setPhoneInput,
                    onSubmitted: (_) => controller.sendOtp(
                      phoneInput: _phone.text,
                    ),
                  ),
                  const SizedBox(height: 16),
                  GlassPrimaryButton(
                    label: context.tr('Send code', 'ကုဒ်ပို့ရန်'),
                    auth: false,
                    loading: state.sending,
                    onPressed: busy
                        ? null
                        : () => controller.sendOtp(phoneInput: _phone.text),
                  ),
                ] else ...[
                  Text(
                    context
                        .tr(
                          'Enter the code we sent to :phone.',
                          'ဖုန်းနံပါတ် :phone သို့ ပို့ထားသော ကုဒ်ကို ထည့်ပါ။',
                        )
                        .replaceAll(
                          ':phone',
                          state.normalizedPhone ?? state.phoneInput,
                        ),
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      height: 1.5,
                    ),
                  ),
                  if (failureMessage != null) ...[
                    const SizedBox(height: 10),
                    GlassBanner(
                      tone: GlassBannerTone.error,
                      message: failureMessage,
                    ),
                  ],
                  OtpPinField(
                    controller: _code,
                    focusNode: _codeFocus,
                    errorText: codeError == null
                        ? null
                        : _errorText(context, codeError),
                    helperText: countdown.expiresRemaining > 0
                        ? context
                              .tr(
                                'Code expires in :time',
                                'ကုဒ် သက်တမ်း :time',
                              )
                              .replaceAll(
                                ':time',
                                formatCountdown(countdown.expiresRemaining),
                              )
                        : null,
                    enabled: !busy,
                    onSubmitted: (_) => verify(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: countdown.canResend
                            ? Align(
                                alignment: Alignment.centerLeft,
                                child: GlassTextButton(
                                  label: context.tr('Resend code', 'ကုဒ်ပြန်ပို့ရန်'),
                                  onPressed: busy ? null : controller.resend,
                                ),
                              )
                            : Text(
                                context
                                    .tr(
                                      'Resend in :time',
                                      'ပြန်ပို့ရန် :time',
                                    )
                                    .replaceAll(
                                      ':time',
                                      formatCountdown(
                                        countdown.resendRemaining,
                                      ),
                                    ),
                                style: TextStyle(
                                  color: palette.muted,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                      ),
                      GlassTextButton(
                        label: context.tr('Change number', 'နံပါတ်ပြောင်းရန်'),
                        onPressed: busy
                            ? null
                            : () {
                                _code.clear();
                                controller.backToPhone();
                              },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GlassPrimaryButton(
                    label: context.tr('Verify code', 'ကုဒ်အတည်ပြုရန်'),
                    auth: false,
                    loading: state.verifying,
                    onPressed: busy ? null : verify,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
