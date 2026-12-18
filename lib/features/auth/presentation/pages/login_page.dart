import 'package:sone_see_yar/core/services/taps.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass_background.dart';
import '../../application/controllers/auth_controller.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final phone = TextEditingController(), password = TextEditingController();
  @override
  void dispose() {
    phone.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);
    final title = context.tr('Sign in', 'အကောင့်ဝင်ရန်');
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: tap(() => Navigator.of(context).maybePop()),
        ),
        title: Text(title),
      ),
      body: GlassBackground(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.username],
              decoration: InputDecoration(
                labelText: context.tr('Phone', 'ဖုန်းနံပါတ်'),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: password,
              obscureText: true,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(
                labelText: context.tr('Password', 'စကားဝှက်'),
              ),
            ),
            const SizedBox(height: 16),
            if (state.hasError)
              Text(
                context.tr(
                  'Sign-in failed. Check your details and connection.',
                  'ဝင်ရောက်မှု မအောင်မြင်ပါ။ ပြန်ကြိုးစားပါ။',
                ),
              ),
            FilledButton(
              onPressed: state.isLoading
                  ? null
                  : tap(
                      () => ref
                          .read(authControllerProvider.notifier)
                          .login(phone.text, password.text),
                    ),
              child: Text(title),
            ),
          ],
        ),
      ),
    );
  }
}
