import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/services/session.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/providers/language.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_field.dart';
import '../../application/controllers/login_controller.dart';
import '../../application/services/auth_deep_link_guard.dart';
import '../utils/auth_messages.dart';
import '../widgets/auth_panel.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/phone_field.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _phoneFocus = FocusNode();
  final _passwordFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(authRedirectProvider.notifier).clear();
    });
  }

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    _phoneFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  String _route(String path, String? next) => Uri(
    path: path,
    queryParameters: next == null ? null : {'next': next},
  ).toString();

  Future<void> _submit() async {
    final next = safeNext(
      GoRouterState.of(context).uri.queryParameters['next'],
    );
    final ok = await ref
        .read(loginControllerProvider.notifier)
        .submit(phoneInput: _phone.text, password: _password.text);
    if (!mounted) return;
    if (ok) {
      context.go(next ?? '/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(
      loginControllerProvider.select((state) => state.clearPasswordCounter),
      (previous, next) {
        if (previous != next) _password.clear();
      },
    );
    ref.listen<AppFailure?>(
      loginControllerProvider.select((state) => state.failure),
      (previous, next) {
        if (next == null) return;
        if (next.code == 'ACCOUNT_SUSPENDED') _password.clear();
        if (next.fieldErrors.containsKey('phone')) {
          _phoneFocus.requestFocus();
        } else if (next.fieldErrors.containsKey('password') ||
            next.code == 'INVALID_CREDENTIALS') {
          _passwordFocus.requestFocus();
        }
      },
    );
    // Keep locale reactive.
    ref.watch(languageProvider);
    final state = ref.watch(loginControllerProvider);
    final route = GoRouterState.of(context);
    final next = safeNext(route.uri.queryParameters['next']);
    final reason = route.uri.queryParameters['reason'];
    final notice = ref.watch(authNoticeProvider);

    Widget? reasonBanner;
    if (!state.attempted && reason != null) {
      final locale = Localizations.localeOf(context).languageCode;
      final message = switch (reason) {
        'logged_out' => context.tr(
          'You have been logged out.',
          'အကောင့်မှ ထွက်ပြီးပါပြီ။',
        ),
        'session_expired' => context.tr(
          'Please log in to continue.',
          'ဆက်လက်အသုံးပြုရန် အကောင့်ဝင်ပါ။',
        ),
        'password_changed' => context.tr(
          'Your password has been changed. Please log in again.',
          'စကားဝှက်ပြောင်းလဲပြီးပါပြီ။ ပြန်လည်ဝင်ရောက်ပါ။',
        ),
        'suspended' =>
          (notice?.message != null && notice!.message!.isNotEmpty)
              ? notice.message!
              : switch (locale) {
                  'zh' => '账户已停用，请联系客服。',
                  'my' => 'သင့်အကောင့်ကို ရပ်ဆိုင်းထားပါသည်။ ပံ့ပိုးကူညီရေးအဖွဲ့ကို ဆက်သွယ်ပါ။',
                  _ => 'Your account has been suspended. Please contact support.',
                },
        _ => null,
      };
      if (message != null) {
        reasonBanner = GlassBanner(
          message: message,
          tone: reason == 'suspended'
              ? GlassBannerTone.error
              : reason == 'password_changed'
              ? GlassBannerTone.success
              : GlassBannerTone.info,
        );
      }
    }

    final failure = state.failure;
    String? failureBannerText;
    if (failure != null) {
      var message = authFailureMessage(context, failure);
      if (state.locked) {
        final countdown = context
            .tr('Try again in :time.', ':time ကြာပြီးနောက် ထပ်စမ်းပါ။')
            .replaceAll(':time', formatCountdown(state.lockoutRemaining));
        message = '$message $countdown';
      }
      final fieldMessage = failure.fieldMessage;
      if (failure.kind != FailureKind.validation ||
          failure.message?.isNotEmpty == true ||
          fieldMessage == null) {
        if (fieldMessage == null || fieldMessage != message) {
          failureBannerText = message;
        }
      }
    }

    final submitting = state.submitting;
    return AuthScaffold(
      onBack: _handleBack,
      child: AuthPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthHeading(
              title: context.tr('Welcome back', 'ပြန်လည်ကြိုဆိုပါတယ်'),
              subtitle: context.tr(
                'Sign in to see your messages and saved items.',
                'ဖုန်းနံပါတ်နဲ့ အကောင့်ဝင်ပါ။',
              ),
            ),
            if (reasonBanner != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: reasonBanner,
              ),
            PhoneField(
              controller: _phone,
              focusNode: _phoneFocus,
              label: context.tr('Mobile number', 'ဖုန်းနံပါတ်'),
              errorText: state.fieldErrors['phone']?.first,
              enabled: !submitting,
              autofocus: reason == null,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _passwordFocus.requestFocus(),
            ),
            GlassPasswordField(
              label: context.tr('Password', 'စကားဝှက်'),
              visibilityKey: 'login',
              controller: _password,
              focusNode: _passwordFocus,
              autofillHints: const [AutofillHints.password],
              enabled: !submitting,
              errorText: state.fieldErrors['password']?.first,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: GlassTextButton(
                label: context.tr(
                  'Forgot password?',
                  'စကားဝှက် မေ့နေပါသလား',
                ),
                onPressed: submitting
                    ? null
                    : () => context.go(_route('/forgot-password', next)),
              ),
            ),
            if (failureBannerText != null)
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 6),
                child: GlassBanner(
                  message: failureBannerText,
                  tone: GlassBannerTone.error,
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 6),
              child: GlassPrimaryButton(
                label: context.tr('Sign in', 'အကောင့်ဝင်ရန်'),
                loading: submitting,
                onPressed: submitting || state.locked ? null : _submit,
              ),
            ),
            AuthSwitchRow(
              prompt: context.tr('New here?', 'အကောင့်မရှိသေးဘူးလား'),
              actionLabel: context.tr('Create account', 'အကောင့်ဖွင့်ရန်'),
              onAction: submitting
                  ? () {}
                  : () => context.go(_route('/register', next)),
            ),
          ],
        ),
      ),
    );
  }
}
