import '../widgets/chat_profile_link.dart';
import '../../../sales/domain/entities/chat_sale.dart';

import 'package:sone_see_yar/shared/widgets/photo_source.dart';
import 'package:sone_see_yar/shared/widgets/glass_background.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_buttons.dart';
import 'package:flutter/cupertino.dart' show CupertinoActivityIndicator;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:sone_see_yar/shared/widgets/glass_skeleton.dart';

import '../../../sales/presentation/widgets/chat_sale_panel.dart';
import '../../../sales/application/controllers/chat_sale_controller.dart';

import 'package:sone_see_yar/features/marketplace/data/models/catalog_dto.dart';
import 'package:sone_see_yar/features/marketplace/presentation/widgets/listing_card.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sone_see_yar/shared/widgets/frost.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/services/taps.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/shared/widgets/action_bar.dart';
import 'package:sone_see_yar/l10n/strings.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

import '../../application/controllers/chat_controller.dart';

import 'dart:async';

import 'package:image_picker/image_picker.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/core/config/environment.dart';

import '../../application/providers/chat_providers.dart';

class ThreadPage extends ConsumerStatefulWidget {
  const ThreadPage({
    super.key,
    required this.id,
    this.direct = false,
    this.listingId,
  });
  final String? listingId;
  final bool direct;
  final String id;
  @override
  ConsumerState<ThreadPage> createState() => _ThreadState();
}

class _ThreadState extends ConsumerState<ThreadPage> {
  final input = TextEditingController();
  Timer? timer, typingEnd, refreshDelay;
  final typing = ValueNotifier(false);
  DateTime? lastTyped;
  bool live = false;
  bool syncing = false;
  void notifyTyping(String text) {
    final now = DateTime.now();
    if (text.trim().isEmpty ||
        !live ||
        lastTyped != null &&
            now.difference(lastTyped!) < const Duration(seconds: 3)) {
      return;
    }
    lastTyped = now;
    unawaited(ref.read(chatRepositoryProvider).typing(id).ignoreFuture());
  }

  Future<void> catchUp() async {
    if (syncing) return;
    syncing = true;
    final rows = ref.read(threadProvider(id)).value?.value['rows'] as List?;
    try {
      if (rows != null && rows.isNotEmpty) {
        final repo = ref.read(chatRepositoryProvider);
        var cursor = rows.last['id'].toString();
        final all = rows.cast<Fields>().toList();
        while (mounted) {
          final response = await repo.messages(
            id,
            query: {'after': cursor, 'limit': 100},
          );
          if (!mounted || response.rows.isEmpty) break;
          all.addAll(response.rows);
          final next = all.last['id'].toString();
          if (next == cursor || response.meta['has_more'] != true) break;
          cursor = next;
        }
        if (mounted) ref.read(historyProvider(id).notifier).merge(all);
      }
    } catch (_) {
      /* The regular page refresh below still runs. */
    } finally {
      syncing = false;
      if (mounted) {
        ref.invalidate(threadProvider(id));
        ref.invalidate(inboxProvider);
        ref.invalidate(unreadProvider);
      }
    }
  }

  Future<void> action(String choice, Fields data) async {
    final other = data['other']?['id'];
    final allowed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr(choice, choice)),
        content: Text(data['listing']?['title'] ?? data['name'] ?? ''),
        actions: [
          TextButton(
            onPressed: tap(() => Navigator.pop(ctx, false)),
            child: Text(context.tr('Cancel', 'မလုပ်တော့ပါ')),
          ),
          FilledButton(
            onPressed: tap(() => Navigator.pop(ctx, true)),
            child: Text(context.tr('Confirm', 'အတည်ပြုရန်')),
          ),
        ],
      ),
    );
    if (!mounted || allowed != true) return;
    try {
      final repo = ref.read(chatRepositoryProvider);

      switch (choice) {
        case 'Hide conversation':
          await repo.hide(id);
        case 'Block user':
          await repo.block(other);
        case 'Unblock user':
          await repo.unblock(other);
      }
      if (!mounted) return;
      ref.invalidate(inboxProvider);
      ref.invalidate(unreadProvider);
      ref.invalidate(blockedProvider);

      ref.invalidate(threadProvider(id));
      if (choice == 'Hide conversation') Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr('Action failed. Please retry.', 'ပြန်ကြိုးစားပါ'),
            ),
          ),
        );
      }
    }
  }

  String get id => widget.id;
  final _selectionScope = Object();
  String? lastRead;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted &&
          !live &&
          ModalRoute.of(context)?.isCurrent == true &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          ref.read(onlineProvider).value != false &&
          !ref.read(threadProvider(id)).isLoading) {
        ref.invalidate(threadProvider(id));
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    typingEnd?.cancel();
    refreshDelay?.cancel();
    typing.dispose();
    input.dispose();
    super.dispose();
  }

  Future<void> mark(String key) async {
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    if (key == lastRead || ModalRoute.of(context)?.isCurrent != true) return;
    lastRead = key;
    try {
      await ref.read(chatRepositoryProvider).markRead(id);
      if (mounted) {
        ref.invalidate(inboxProvider);
        ref.invalidate(unreadProvider);
      }
    } catch (_) {
      lastRead = null;
    }
  }

  Future<void> photo(String? attachmentId) async {
    try {
      final source = await choosePhotoSource(context);
      if (!mounted || source == null) return;
      final image = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1440,
        maxHeight: 1440,
        imageQuality: 78,
      );
      if (image == null) return;
      if (await image.length() > 10485760) throw const FormatException();
      final bytes = await image.readAsBytes();
      if (mounted) {
        await ref
            .read(sendProvider(id).notifier)
            .send(
              '',
              listingId: attachmentId,
              photo: (name: image.name, bytes: bytes),
            );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr('Choose a photo under 10 MB', '10 MB အောက်ပုံ ရွေးပါ'),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final thread = ref.watch(threadProvider(id));
    final meta = thread.value?.value ?? <String, dynamic>{};
    final initial = widget.direct ? null : widget.listingId;
    final selected =
        ref.watch(selectedSaleProvider(_selectionScope)) ?? initial;
    final card = selected == null
        ? meta['listing']
        : conversationListings(meta)[selected];
    final attachmentId =
        selected ?? (widget.direct ? null : card?['id']?.toString());

    if (ModalRoute.of(context)?.isCurrent == true) {
      ref.listen(chatEventsProvider, (_, next) {
        if (!next.hasValue || next.isLoading) return;
        final event = next.value;
        if (event == null || !mounted) return;
        if (event.event == 'disconnected') {
          live = false;
          return;
        }
        if (event.event == 'connected') {
          if (!live) {
            live = true;
            catchUp();
          }
          return;
        }
        final conversation = event.data['conversation'];
        if ((event.data['conversation_id'] ??
                (conversation is Fields ? conversation['id'] : null)) !=
            id) {
          return;
        }
        if (event.event == 'typing') {
          typing.value = true;
          typingEnd?.cancel();
          typingEnd = Timer(
            const Duration(seconds: 4),
            () => typing.value = false,
          );
        } else {
          typing.value = false;
          refreshDelay?.cancel();
          refreshDelay = Timer(const Duration(milliseconds: 180), () {
            if (mounted) {
              ref.invalidate(threadProvider(id));
              ref.invalidate(inboxProvider);

              ref.invalidate(unreadProvider);
            }
          });
        }
      });
    } else {
      live = false;
    }
    final send = ref.watch(sendProvider(id));
    final can =
        thread.value?.value['can'] == true &&
        ref.watch(onlineProvider).value != false;
    ref.listen(threadProvider(id), (prev, next) {
      final result = next.value;
      if (result == null || result.saved || next.isLoading) return;

      final rows = result.value['rows'] as List;
      final old = prev?.value?.value['rows'] as List?;
      if (old != null &&
          old.isNotEmpty &&
          rows.isNotEmpty &&
          old.first['id'] != rows.first['id'] &&
          rows.any((v) => v['id'] == old.last['id'])) {
        ref.read(historyProvider(id).notifier).merge(old.cast<Fields>());
      }
      if (rows.isNotEmpty && rows.last['is_mine'] != true) {
        mark(rows.last['id'].toString());
      }
    });
    return Scaffold(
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
        title: ChatProfileLink(
          meta['other'] as Fields?,
          threadId: id,
          unavailable: meta['reason'] == 'user_unavailable',
          child: _ChatTitle(
            name: meta['name'] ?? context.tr('Messages', 'စာများ'),
            online:
                meta['other']?['is_online'] == true &&
                thread.value?.saved != true &&
                ref.watch(
                  onlineProvider.select((state) => state.value != false),
                ),
            typing: typing,
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            onOpened: tap(() {}),
            onSelected: (choice) => tap(() => action(choice, meta))(),
            itemBuilder: (_) => [
              for (final text in [
                if (meta['other']?['id'] != null)
                  meta['blocked'] == true ? 'Unblock user' : 'Block user',
                'Hide conversation',
              ])
                PopupMenuItem(value: text, child: Text(context.tr(text, text))),
            ],
          ),
          IconButton(
            onPressed: tap(() => ref.invalidate(threadProvider(id))),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: GlassBackground(
        child: SafeArea(
          child: Column(
            children: [
              if (card case final Fields item
                  when item['title'] is String && item['id'] != null)
                ListTile(
                  leading: ListingPhotoHero(
                    id: item['id'].toString(),
                    origin: 'thread-$id',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox.square(
                        dimension: 52,
                        child:
                            (item['image']?['thumb'] ??
                                    item['cover_image']?['thumb'])
                                is String
                            ? CachedNetworkImage(
                                imageUrl:
                                    item['image']?['thumb'] ??
                                    item['cover_image']?['thumb'],
                                fit: BoxFit.cover,
                                memCacheWidth: 156,
                                placeholder: (_, _) => const GlassSkeleton(),
                                errorWidget: (_, _, _) =>
                                    const Icon(LucideIcons.image),
                              )
                            : const Frost(
                                radius: 14,
                                child: Center(child: Icon(LucideIcons.tag)),
                              ),
                      ),
                    ),
                  ),
                  title: Text(
                    item['title'],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(item['price_display'] ?? ''),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: tap(
                    () => openListing(
                      context,
                      item.toListing(),
                      origin: 'thread-$id',
                    ),
                  ),
                ),
              ChatSalePanel(
                chat: id,
                details: meta,
                scope: _selectionScope,
                initialListing: initial,
              ),
              Expanded(
                child: thread.when(
                  skipLoadingOnReload: true,
                  loading: () => const Padding(
                    padding: EdgeInsets.all(16),
                    child: GlassSkeleton(height: 64, rows: 5),
                  ),
                  error: (error, _) => RetryPanel(
                    () => ref.invalidate(threadProvider(id)),
                    error: error,
                  ),
                  data: (data) => MessageList(id, data),
                ),
              ),
              if (send.hasError)
                Text(
                  context.tr(
                    'Not sent. Try again.',
                    'မပို့နိုင်ပါ။ ထပ်စမ်းပါ။',
                  ),
                ),
              if (thread.value?.value['can'] == false)
                Text(context.tr('Read only', 'ဖတ်ရန်သာ')),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 16, 12),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: !can || send.isLoading
                          ? null
                          : tap(() => photo(attachmentId)),
                      icon: const Icon(Icons.photo_outlined),
                    ),
                    Expanded(
                      child: Frost(
                        radius: 22,
                        blur: 14,
                        colors: Theme.of(context).brightness == Brightness.dark
                            ? const [Color(0xff283853), Color(0xff1c2940)]
                            : const [Color(0xeaffffff), Color(0x77ffffff)],
                        child: TextField(
                          enabled: can,
                          controller: input,
                          onChanged: can ? notifyTyping : null,
                          maxLength: 2000,
                          minLines: 1,
                          maxLines: 4,
                          decoration: InputDecoration(
                            counterText: '',
                            filled: false,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            hintText: context.tr('Message…', 'စာရေးရန်…'),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: send.isLoading
                          ? const Frost(
                              child: SizedBox.square(
                                dimension: 42,
                                child: Center(
                                  child: CupertinoActivityIndicator(),
                                ),
                              ),
                            )
                          : GlassIconButton(
                              icon: Icons.send_rounded,
                              semanticLabel: context.tr('Send', 'ပို့ရန်'),
                              enabled: can,
                              onTap: () async {
                                final text = input.text;
                                final sent = await ref
                                    .read(sendProvider(id).notifier)
                                    .send(text.trim(), listingId: attachmentId);
                                if (mounted && sent && input.text == text) {
                                  input.clear();
                                }
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatTitle extends StatelessWidget {
  const _ChatTitle({
    required this.name,
    required this.online,
    required this.typing,
  });

  final String name;
  final bool online;
  final ValueNotifier<bool> typing;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ValueListenableBuilder<bool>(
      valueListenable: typing,
      child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      builder: (context, active, title) {
        final color = active
            ? (dark ? const Color(0xff93c5fd) : blue)
            : (dark ? const Color(0xff6ee7b7) : const Color(0xff047857));
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: title!),
            if (active || online)
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 7, color: color),
                      const SizedBox(width: 5),
                      Text(
                        active
                            ? context.tr('Typing…', 'စာရိုက်နေသည်…')
                            : context.tr('Online', 'လိုင်းပေါ်ရှိသည်'),
                        style: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class MessageList extends ConsumerWidget {
  const MessageList(this.id, this.data, {super.key});
  final String id;
  final Snapshot<Fields> data;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider(id));
    final rows = {
      for (final row in [
        ...history.rows,
        ...(data.value['rows'] as List).cast<Fields>(),
      ])
        row['id']: row,
    }.values.toList();
    return Column(
      children: [
        if (data.saved && !data.refreshing)
          RetryPanel(() => ref.invalidate(threadProvider(id)), saved: true),
        Expanded(
          child: ListView.builder(
            reverse: true,
            itemCount: rows.length + 1,
            itemBuilder: (_, i) {
              if (i == rows.length) {
                if (rows.isEmpty) {
                  return Center(
                    child: Text(
                      context.tr('Start the conversation', 'စာစပို့ပါ'),
                    ),
                  );
                }
                if (history.end || data.value['more'] != true) {
                  return const SizedBox.shrink();
                }
                return TextButton(
                  onPressed: history.busy
                      ? null
                      : tap(
                          () => ref
                              .read(historyProvider(id).notifier)
                              .older(rows.first['id']),
                        ),
                  child: Text(
                    history.failed
                        ? context.tr('Retry', 'ပြန်စမ်းရန်')
                        : context.tr('Older messages', 'စာဟောင်းများ'),
                  ),
                );
              }
              return Bubble(rows[rows.length - 1 - i]);
            },
          ),
        ),
      ],
    );
  }
}

class Bubble extends ConsumerWidget {
  const Bubble(this.row, {super.key});
  final Fields row;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final mine = row['is_mine'] == true;
    final image = Uri.tryParse(row['image']?['medium'] ?? '');
    final safe =
        image != null &&
        image.scheme == 'https' &&
        image.origin == Uri.parse(Environment.baseUrl).origin;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .9,
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: mine
                ? const [
                    Color(0xff50baff),
                    Color(0xff355eea),
                    Color(0xff684deb),
                  ]
                : dark
                ? const [Color(0xff33435a), Color(0xff1d2b40)]
                : const [Color(0xfaffffff), Color(0x94ffffff)],
            stops: mine ? const [0, .68, 1] : null,
          ),
          border: Border.all(
            color: mine || dark ? Colors.white24 : Colors.white,
          ),
          boxShadow: [
            BoxShadow(
              color: mine ? const Color(0x351453d5) : const Color(0x15132f64),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (row['listing'] case final Fields card
                when card['id'] != null && card['title'] is String)
              PressScale(
                onTap: () => openListing(
                  context,
                  card.toListing(),
                  origin: 'message-${row["id"]}',
                ),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.tag,
                        size: 15,
                        color: mine || dark ? Colors.white : ink,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          card['title'],
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: mine || dark ? Colors.white : ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (row['listing_id'] != null)
              Text(
                context.tr('No longer available', 'မရရှိနိုင်တော့ပါ'),
                style: TextStyle(color: mine || dark ? Colors.white : ink),
              ),
            if (safe && row["image_removed"] != true)
              Image.network(
                image.toString(),
                headers: {
                  'Authorization': 'Bearer ${ref.watch(sessionTokenProvider)}',
                },
                width: 190,
                cacheWidth: 480,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.broken_image_outlined),
              )
            else
              Text(
                row['image_removed'] == true
                    ? context.tr('Photo no longer available', 'ပုံမရှိတော့ပါ')
                    : row['body'] ?? '📷',
                style: TextStyle(color: mine || dark ? Colors.white : ink),
              ),
            if (mine)
              Icon(
                row['read_at'] != null ? Icons.done_all : Icons.done,
                size: 14,
                color: Colors.white70,
              ),
          ],
        ),
      ),
    );
  }
}

extension on Future<Payload> {
  Future<void> ignoreFuture() async {
    try {
      await this;
    } catch (_) {
      /* Ephemeral typing event. */
    }
  }
}
