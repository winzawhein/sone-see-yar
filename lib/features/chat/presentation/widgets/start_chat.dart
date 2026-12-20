import 'package:sone_see_yar/shared/widgets/glass/glass_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sone_see_yar/l10n/strings.dart';

import 'package:sone_see_yar/core/services/session.dart';

import '../../application/controllers/chat_controller.dart';
import '../../application/providers/chat_providers.dart';

final _opening = NotifierProvider.autoDispose.family<Opening, bool, String>(
  Opening.new,
);

class Opening extends Notifier<bool> {
  Opening(this.id);
  final String id;
  @override
  bool build() => false;
  Future<String?> start() async {
    if (state) return null;
    state = true;
    try {
      final result = await ref.read(chatRepositoryProvider).start(id);
      if (!ref.mounted) return null;
      ref.invalidate(inboxProvider);
      return result.object['conversation']['id'] as String;
    } finally {
      if (ref.mounted) state = false;
    }
  }
}

class StartChat extends ConsumerWidget {
  const StartChat(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => GlassPrimaryButton(
    auth: false,
    minHeight: 50,
    label: context.tr('Chat with seller', 'ရောင်းသူနှင့် စကားပြောရန်'),
    icon: Icons.chat_bubble_outline,
    loading: ref.watch(_opening(id)),
    onPressed: ref.watch(_opening(id))
        ? null
        : () async {
            if (ref.read(sessionTokenProvider) == null) {
              context.go(
                Uri(
                  path: '/login',
                  queryParameters: const {'next': '/chat'},
                ).toString(),
              );
              return;
            }
            try {
              final thread = await ref.read(_opening(id).notifier).start();
              if (context.mounted && thread != null) {
                context.push('/chat/$thread');
              }
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      context.tr(
                        'Cannot start this conversation. Check the listing and connection.',
                        'စကားပြောခန်း ဖွင့်မရပါ',
                      ),
                    ),
                  ),
                );
              }
            }
          },
  );
}
