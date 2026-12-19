import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_field.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_toast.dart';
import '../../../auth/presentation/utils/auth_messages.dart';
import '../../application/controllers/profile_controller.dart';
import '../utils/profile_copy.dart';
import '../widgets/profile_shell.dart';

class ChangePasswordPage extends ConsumerStatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  final _currentFocus = FocusNode();
  final _newFocus = FocusNode();
  final _confirmFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(profileControllerProvider.notifier).clearFeedback();
      }
    });
  }

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    _currentFocus.dispose();
    _newFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await ref
        .read(profileControllerProvider.notifier)
        .changePassword(
          currentPassword: _current.text,
          newPassword: _new.text,
          confirmation: _confirm.text,
        );
    if (ok && mounted) {
      _current.clear();
      _new.clear();
      _confirm.clear();
    }
  }

  String _error(BuildContext context, String code) =>
      profileErrorText(context, code);

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final action = ref.watch(profileControllerProvider);
    final busy = action.isPending('password');
    final errors = action.fieldErrors;
    final currentError = errors['current_password']?.first;
    final passwordErrors = errors['password'] ?? const <String>[];
    final mismatch = passwordErrors.any(
      (item) =>
          item == 'password_mismatch' ||
          item.contains('match') ||
          item.contains('confirmation'),
    );
    final newError = passwordErrors.where((item) {
      return !(item == 'password_mismatch' || item.contains('match') || item.contains('confirmation'));
    }).firstOrNull ?? (mismatch ? null : errors['password_confirmation']?.first);
    final confirmError = mismatch ? passwordErrors.first : null;

    ref.listen<ProfileActionState>(profileControllerProvider, (previous, next) {
      if (!mounted) return;
      final failure = next.failure;
      if (failure != null &&
          failure != previous?.failure &&
          next.fieldErrors.isEmpty) {
        showGlassToast(
          context,
          failure.message ?? authFailureMessage(context, failure),
          tone: GlassBannerTone.error,
        );
        return;
      }
      final message = next.message;
      if (message != null &&
          message != previous?.message &&
          next.failure == null) {
        showGlassToast(context, message, tone: GlassBannerTone.success);
      }
    });

    return ProfileSubPageScaffold(
      title: context.tr('Change password', 'စကားဝှက် ပြောင်းရန်'),
      onBack: () {
        if (context.canPop()) {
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
                Text(
                  context.tr(
                    'Choose a new password for your account.',
                    'သင့်အကောင့်အတွက် စကားဝှက်အသစ် ရွေးပါ။',
                  ),
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                GlassPasswordField(
                  label: context.tr('Current password', 'လက်ရှိစကားဝှက်'),
                  visibilityKey: 'settings_current_password',
                  controller: _current,
                  focusNode: _currentFocus,
                  autofillHints: const [AutofillHints.password],
                  enabled: !busy,
                  errorText: currentError == null
                      ? null
                      : _error(context, currentError),
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _newFocus.requestFocus(),
                ),
                GlassPasswordField(
                  label: context.tr('New password', 'စကားဝှက်အသစ်'),
                  visibilityKey: 'settings_new_password',
                  controller: _new,
                  focusNode: _newFocus,
                  autofillHints: const [AutofillHints.newPassword],
                  helperText: context.tr(
                    'At least 8 characters.',
                    'အနည်းဆုံး ၈ လုံး။',
                  ),
                  enabled: !busy,
                  errorText: newError == null ? null : _error(context, newError),
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _confirmFocus.requestFocus(),
                ),
                GlassPasswordField(
                  label: context.tr('Confirm password', 'စကားဝှက် ထပ်ထည့်ပါ'),
                  visibilityKey: 'settings_confirm_password',
                  controller: _confirm,
                  focusNode: _confirmFocus,
                  autofillHints: const [AutofillHints.newPassword],
                  enabled: !busy,
                  errorText: confirmError == null
                      ? null
                      : _error(context, confirmError),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 12),
                GlassPrimaryButton(
                  label: context.tr('Change password', 'စကားဝှက် ပြောင်းရန်'),
                  auth: false,
                  loading: busy,
                  onPressed: busy ? null : _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
