import 'package:sone_see_yar/app/theme/app_colors.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_buttons.dart';
import 'package:sone_see_yar/shared/widgets/glass_skeleton.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_states.dart';
import 'package:sone_see_yar/shared/widgets/offline_signal.dart';

import '../../application/providers/chat_providers.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sone_see_yar/shared/widgets/frost.dart';
import 'package:sone_see_yar/shared/widgets/page_footer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sone_see_yar/core/services/taps.dart';
import 'package:sone_see_yar/shared/widgets/action_bar.dart';
import 'package:sone_see_yar/l10n/strings.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

import '../../application/controllers/chat_controller.dart';

import 'package:sone_see_yar/shared/widgets/glass_background.dart';

class ChatPage extends ConsumerWidget {
  const ChatPage({super.key, required this.title});
  final String title;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(moreChatsProvider);
    final inbox = ref.watch(inboxProvider);
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: const ActionBar(index: 1),
      appBar: AppBar(
        centerTitle: true,
        scrolledUnderElevation: 0,
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? null
            : const Color(0xfff3f7ff),
        titleTextStyle: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontSize: 18, fontWeight: FontWeight.w800),
        leadingWidth: 72,
        leading: const GlassBack(),
        title: Text(title),
        actions: [
          IconButton(
            tooltip: context.tr('Blocked users', 'ပိတ်ထားသူများ'),
            icon: const Icon(LucideIcons.userRoundX),
            onPressed: tap(
              () => showModalBottomSheet<void>(
                context: context,
                showDragHandle: true,
                builder: (_) => const BlockedUsers(),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: tap(() => ref.invalidate(inboxProvider)),
          ),
        ],
      ),
      body: GlassBackground(
        child: inbox.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: GlassSkeleton(height: 64, rows: 5),
          ),
          error: (error, _) {
            if (!isOfflineFailure(error)) {
              return RetryPanel(
                () => ref.invalidate(inboxProvider),
                error: error,
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 128),
              children: [
                GlassErrorState(
                  error: error,
                  message: context.tr(
                    'Reconnect to the internet and retry to see your messages.',
                    'စာတွေကြည့်ဖို့ အင်တာနက်ပြန်ချိတ်ပြီး ထပ်စမ်းပါ။',
                    '请重新连接网络后重试，以查看消息。',
                  ),
                  onRetry: () => ref.invalidate(inboxProvider),
                ),
              ],
            );
          },
          data: (list) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(inboxProvider);
              await AsyncValue.guard(() => ref.read(inboxProvider.future));
            },
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 112),
              itemCount:
                  list.value.items.length +
                  page.extra.length +
                  1 +
                  (page.more && !list.saved ? 1 : 0),
              itemBuilder: (_, i) {
                if (i == 0) {
                  return Column(
                    children: [
                      if (list.saved && !list.refreshing)
                        RetryPanel(
                          () => ref.invalidate(inboxProvider),
                          saved: true,
                        ),
                      if (list.value.items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            context.tr(
                              'No conversations yet. Message a seller from Home.',
                              'စကားပြောခန်း မရှိသေးပါ။ ပင်မမှ ရောင်းသူကို စာပို့ပါ။',
                            ),
                          ),
                        ),
                    ],
                  );
                }
                final items = list.value.items;
                if (i > items.length + page.extra.length) {
                  return PageFooter(
                    busy: page.busy,
                    failed: page.failed,
                    next: ref.read(moreChatsProvider.notifier).next,
                  );
                }
                return ConversationTile(
                  i <= items.length
                      ? items[i - 1]
                      : page.extra[i - 1 - items.length],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class ConversationTile extends StatelessWidget {
  const ConversationTile(this.row, {super.key});
  final Fields row;
  @override
  Widget build(BuildContext context) {
    final name = row['other_user']?['name'] as String? ?? '—';
    final last = row['last_message'];
    final count = row['unread_count'] as int? ?? 0;
    final listing = row['last_shared_listing'] ?? row['listing'];
    final image =
        (listing?['image']?['thumb'] ?? listing?['cover_image']?['thumb'])
            as String?;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return PressScale(
      onTap: () => context.push('/chat/${row['id']}'),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppPalette.of(context).line),
          ),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 2,
            vertical: 9,
          ),
          horizontalTitleGap: 10,
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox.square(
              dimension: 52,
              child: image == null
                  ? Frost(
                      radius: 14,
                      child: Icon(
                        LucideIcons.messageCircle,
                        color: AppPalette.of(context).brand,
                      ),
                    )
                  : CachedNetworkImage(
                      imageUrl: image,
                      placeholder: (_, _) => const GlassSkeleton(),
                      fit: BoxFit.cover,
                      memCacheWidth: 156,
                      errorWidget: (_, _, _) => const Icon(LucideIcons.image),
                    ),
            ),
          ),
          title: Text(
            listing?['title'] ?? name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              color: dark ? Colors.white : ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            last?['body'] ?? (last?['type'] == 'image' ? '📷' : name),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: dark ? Colors.white70 : muted,
            ),
          ),
          trailing: count > 0
              ? Badge.count(count: count)
              : Icon(
                  LucideIcons.chevronRight,
                  size: 20,
                  color: dark ? Colors.white : ink,
                ),
        ),
      ),
    );
  }
}

class BlockedUsers extends ConsumerWidget {
  const BlockedUsers({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => SafeArea(
    child: ref
        .watch(blockedProvider)
        .when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: GlassSkeleton(height: 64, rows: 5),
          ),
          error: (error, _) =>
              RetryPanel(() => ref.invalidate(blockedProvider), error: error),
          data: (users) => ListView(
            children: [
              ListTile(
                title: Text(context.tr('Blocked users', 'ပိတ်ထားသူများ')),
              ),
              if (users.isEmpty)
                Center(child: Text(context.tr('No blocked users', 'မရှိပါ'))),
              for (final user in users)
                ListTile(
                  title: Text(user['name'] ?? user['user']?['name'] ?? ''),
                  trailing: TextButton(
                    onPressed: tap(() async {
                      try {
                        await ref
                            .read(chatRepositoryProvider)
                            .unblock(user['id'] ?? user['user']['id']);
                        if (context.mounted) {
                          ref.invalidate(blockedProvider);
                          ref.invalidate(inboxProvider);
                          ref.invalidate(threadProvider);
                        }
                      } catch (_) {
                        if (context.mounted) Navigator.pop(context);
                      }
                    }),
                    child: Text(context.tr('Unblock', 'ပြန်ဖွင့်ရန်')),
                  ),
                ),
            ],
          ),
        ),
  );
}
