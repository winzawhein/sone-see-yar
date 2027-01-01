import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../application/controllers/account_codes.dart';

class AccountVerification extends ConsumerStatefulWidget {
  const AccountVerification({
    super.key,
    required this.email,
    required this.enabled,
    this.onDelete,
  });
  final String email;
  final bool enabled;
  final Future<void> Function(String)? onDelete;
  @override
  ConsumerState<AccountVerification> createState() =>
      _AccountVerificationState();
}

class _AccountVerificationState extends ConsumerState<AccountVerification> {
  final input = TextEditingController();
  @override
  void didUpdateWidget(AccountVerification old) {
    super.didUpdateWidget(old);
    if (old.email != widget.email) input.clear();
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deletion = widget.onDelete != null;
    final provider = accountCodeProvider((
      deletion: deletion,
      email: widget.email,
    ));
    final status = ref.watch(provider);
    final disabled = !widget.enabled || status.busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        if (!deletion)
          Text(
            context.tr(
              'Verify ${widget.email}',
              '${widget.email} ကို အတည်ပြုပါ',
              '验证 ${widget.email}',
            ),
          ),
        GlassSecondaryButton(
          icon: Icons.mark_email_read_outlined,
          label: status.wait > 0
              ? context.tr(
                  'Resend in ${status.wait}s',
                  '${status.wait} စက္ကန့်အကြာ ပြန်ပို့ရန်',
                  '${status.wait}秒后重发',
                )
              : status.sent
              ? context.tr('Resend code', 'ကုဒ်ပြန်ပို့ရန်', '重新发送')
              : deletion
              ? context.tr(
                  'Get deletion code',
                  'အကောင့်ဖျက်ရန် ကုဒ်တောင်းမည်',
                  '获取删除验证码',
                )
              : context.tr(
                  'Send verification code',
                  'အတည်ပြုကုဒ် ပို့ရန်',
                  '发送验证码',
                ),
          loading: status.busy && !status.sent,
          onPressed: disabled || status.wait > 0
              ? null
              : () {
                  input.clear();
                  ref.read(provider.notifier).run();
                },
        ),
        if (status.sent) ...[
          TextField(
            controller: input,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: context.tr('6-digit code', 'ဂဏန်း ၆ လုံး', '6 位验证码'),
            ),
          ),
          ValueListenableBuilder(
            valueListenable: input,
            builder: (_, value, _) => GlassPrimaryButton(
              label: deletion
                  ? context.tr(
                      'Verify to continue',
                      'အတည်ပြုပြီး ဆက်လုပ်ရန်',
                      '验证并继续',
                    )
                  : context.tr('Verify email', 'အီးမေးလ်အတည်ပြုရန်', '验证邮箱'),
              loading: status.busy,
              onPressed: disabled || value.text.length != 6
                  ? null
                  : () async {
                      final token = await ref
                          .read(provider.notifier)
                          .run(value.text);
                      if (mounted && token != null) {
                        input.clear();
                        await widget.onDelete?.call(token);
                      }
                    },
            ),
          ),
        ],
        if (status.error != null)
          Text(
            status.sent
                ? context.tr(
                    'Check the code and try again.',
                    'ကုဒ်ကို စစ်ပြီး ထပ်စမ်းပါ။',
                    '请检查验证码并重试。',
                  )
                : context.tr(
                    'Could not send code. Please try again.',
                    'ကုဒ်မပို့နိုင်ပါ။ ထပ်စမ်းပါ။',
                    '发送失败，请重试。',
                  ),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}
