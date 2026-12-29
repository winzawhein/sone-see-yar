import 'package:sone_see_yar/shared/widgets/glass/glass_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sone_see_yar/l10n/strings.dart';

import 'package:sone_see_yar/core/services/session.dart';

import '../../application/controllers/chat_controller.dart';
import '../../application/providers/chat_providers.dart';

typedef _Target = ({String id, bool direct});

final _opening = NotifierProvider.autoDispose.family<_Opening, bool, _Target>(
  _Opening.new,
);

class _Opening extends Notifier<bool> {
  _Opening(this.target);
  final _Target target;
  @override
  bool build() => false;
  Future<String?> start() async {
    if (state) return null;
    state = true;
    try {
      final repo = ref.read(chatRepositoryProvider);
      final result = target.direct
          ? await repo.direct(target.id)
          : await repo.start(target.id);
      if (!ref.mounted) return null;

      final data = result.object;
      final id = (data['conversation'] ?? data)['id']?.toString();
      if (id == null || id.isEmpty) {
        throw const FormatException('Missing conversation ID');
      }
      ref.invalidate(inboxProvider);
      ref.invalidate(threadProvider(id));
      return id;
    } finally {
      if (ref.mounted) state = false;
    }
  }
}

class StartChat extends ConsumerWidget {
  const StartChat(this.id, {super.key}) : direct = false;
  const StartChat.profile(this.id, {super.key}) : direct = true;
  final bool direct;
  _Target get _target => (id: id, direct: direct);
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => GlassPrimaryButton(
    auth: false,
    minHeight: 50,
    label: direct
        ? context.tr('Message', 'စာပို့ရန်', '发消息')
        : context.tr('Chat with seller', 'ရောင်းသူနှင့် စကားပြောရန်'),
    icon: Icons.chat_bubble_outline,
    loading: ref.watch(_opening(_target)),
    onPressed: ref.watch(_opening(_target))
        ? null
        : () async {
            if (ref.read(sessionTokenProvider) == null) {
              context.go(
                Uri(
                  path: '/login',
                  queryParameters: {
                    'next': direct
                        ? '/sellers/${Uri.encodeComponent(id)}'
                        : '/listing/${Uri.encodeComponent(id)}',
                  },
                ).toString(),
              );
              return;
            }
            try {
              final thread = await ref.read(_opening(_target).notifier).start();
              if (context.mounted && thread != null) {
                if (ModalRoute.of(context)?.isCurrent != true) return;
                if (direct &&
                    GoRouterState.of(context).extra == thread &&
                    context.canPop()) {
                  context.pop();
                  return;
                }
                context.push(
                  Uri(
                    pathSegments: ['', 'chat', thread],
                    queryParameters: direct
                        ? const {'direct': '1'}
                        : {'listing_id': id},
                  ).toString(),
                );
              }
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      direct
                          ? context.tr(
                              'Unable to open chat. Please try again.',
                              'စကားပြောခန်း ဖွင့်မရပါ။ ထပ်စမ်းပါ။',
                              '无法打开聊天，请重试。',
                            )
                          : context.tr(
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
