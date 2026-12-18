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
  const ThreadPage({super.key, required this.id});
  final String id;
  @override
  ConsumerState<ThreadPage> createState() => _ThreadState();
}

class _ThreadState extends ConsumerState<ThreadPage> {
  final input = TextEditingController();
  Timer? timer;
  String get id => widget.id;
  String? lastRead;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted &&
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
    input.dispose();
    super.dispose();
  }

  Future<void> mark(String key) async {
    if (key == lastRead || ModalRoute.of(context)?.isCurrent != true) return;
    lastRead = key;
    try {
      await ref.read(chatRepositoryProvider).markRead(id);
      if (mounted) ref.invalidate(inboxProvider);
    } catch (_) {
      lastRead = null;
    }
  }

  Future<void> photo() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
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
            .send('', photo: (name: image.name, bytes: bytes));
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
    final send = ref.watch(sendProvider(id));
    final can =
        thread.value?.value['can'] == true &&
        ref.watch(onlineProvider).value != false;
    ref.listen(threadProvider(id), (_, next) {
      final result = next.value;
      if (result == null || result.saved || next.isLoading) return;
      final rows = result.value['rows'] as List;
      if (rows.isNotEmpty && rows.last['is_mine'] != true) {
        mark(rows.last['id'].toString());
      }
    });
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 72,
        leading: const GlassBack(),
        title: Text(
          thread.value?.value['name'] ?? context.tr('Messages', 'စာများ'),
        ),
        actions: [
          IconButton(
            onPressed: tap(() => ref.invalidate(threadProvider(id))),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: thread.when(
                skipLoadingOnReload: true,
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) =>
                    RetryPanel(() => ref.invalidate(threadProvider(id))),
                data: (data) => MessageList(id, data),
              ),
            ),
            if (send.hasError)
              Text(
                context.tr('Not sent. Try again.', 'မပို့နိုင်ပါ။ ထပ်စမ်းပါ။'),
              ),
            if (thread.value?.value['can'] == false)
              Text(context.tr('Read only', 'ဖတ်ရန်သာ')),
            Row(
              children: [
                IconButton(
                  onPressed: !can || send.isLoading ? null : tap(photo),
                  icon: const Icon(Icons.photo_outlined),
                ),
                Expanded(
                  child: TextField(
                    controller: input,
                    maxLength: 2000,
                    minLines: 1,
                    maxLines: 4,
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: context.tr('Message', 'စာရေးရန်'),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send_rounded),
                  onPressed: !can || send.isLoading
                      ? null
                      : tap(() async {
                          final text = input.text;
                          final sent = await ref
                              .read(sendProvider(id).notifier)
                              .send(text.trim());
                          if (mounted && sent && input.text == text) {
                            input.clear();
                          }
                        }),
                ),
              ],
            ),
          ],
        ),
      ),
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
        if (data.saved)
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
          maxWidth: MediaQuery.sizeOf(context).width * .78,
        ),
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: mine ? const Color(0xff305ed7) : Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (safe)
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
                row['body'] ?? '📷',
                style: TextStyle(color: mine ? Colors.white : Colors.black87),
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
