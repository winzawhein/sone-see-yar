import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/models/payload.dart';
import '../../../../l10n/strings.dart';

class ChatProfileLink extends StatelessWidget {
  const ChatProfileLink(
    this.person, {
    super.key,
    required this.child,
    this.unavailable = false,
    this.threadId,
  });
  final Fields? person;
  final Widget child;
  final bool unavailable;
  final String? threadId;
  @override
  Widget build(BuildContext context) {
    final id = person?['id']?.toString().trim() ?? '';
    if (id.isEmpty || unavailable || person?['is_available'] == false) {
      return child;
    }
    return Semantics(
      button: true,
      label: context.tr('View profile', 'ကိုယ်ရေးကြည့်ရန်', '查看个人资料'),
      child: PressScale(
        onTap: () => context.push(
          '/sellers/${Uri.encodeComponent(id)}',
          extra: threadId,
        ),
        child: child,
      ),
    );
  }
}
