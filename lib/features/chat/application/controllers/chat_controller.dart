import 'package:sone_see_yar/shared/models/batch.dart';
import 'package:sone_see_yar/shared/providers/pagination.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

import '../providers/chat_providers.dart';

import 'package:uuid/uuid.dart';

final inboxProvider = StreamProvider.autoDispose((ref) {
  final repo = ref.watch(chatRepositoryProvider);
  return cached<Batch<Fields>>(
    ref,
    'inbox',
    () async => inboxBatch(await repo.conversations()),
    (raw) => (
      items: ((raw as Fields)['items'] as List).cast<Fields>(),
      pages: raw['pages'] as int,
    ),
    (v) => {'items': v.items, 'pages': v.pages},
    private: true,
  );
}, retry: (_, _) => null);
final threadProvider = StreamProvider.autoDispose
    .family<Snapshot<Fields>, String>((ref, id) {
      final repo = ref.watch(chatRepositoryProvider);
      return cached<Fields>(
        ref,
        'thread.$id',
        () async {
          final data = await Future.wait([repo.details(id), repo.messages(id)]);
          return {
            'name': data.first.object['other_user']?['name'],
            'can': data.first.object['can_send'] != false,
            'rows': data.last.rows.toList(),
            'more': data.last.meta['has_more'] == true,
          };
        },
        (raw) => raw as Fields,
        (v) => v,
        private: true,
      );
    }, retry: (_, _) => null);
final historyProvider = NotifierProvider.autoDispose
    .family<History, HistoryState, String>(History.new);
typedef HistoryState = ({List<Fields> rows, bool busy, bool end, bool failed});

class History extends Notifier<HistoryState> {
  History(this.id);
  final String id;
  @override
  HistoryState build() => (rows: [], busy: false, end: false, failed: false);
  Future<void> older(String cursor) async {
    if (state.busy || state.end) return;
    final rows = state.rows;
    state = (rows: rows, busy: true, end: false, failed: false);
    try {
      final result = await ref
          .read(chatRepositoryProvider)
          .messages(id, query: {'before': cursor});
      if (ref.mounted) {
        state = (
          rows: [...result.rows, ...rows],
          busy: false,
          end: result.meta['has_more'] != true,
          failed: false,
        );
      }
    } catch (_) {
      if (ref.mounted) {
        state = (rows: rows, busy: false, end: false, failed: true);
      }
    }
  }
}

final sendProvider = AsyncNotifierProvider.autoDispose
    .family<Sender, void, String>(Sender.new);

class Sender extends AsyncNotifier<void> {
  Sender(this.id);
  final String id;
  String? _last;
  String _key = '';
  @override
  void build() {}
  Future<bool> send(String body, {Upload? photo}) async {
    if (state.isLoading || (body.isEmpty && photo == null)) return false;
    final identity = photo == null
        ? 'text:$body'
        : 'photo:${photo.name}:${photo.bytes.length}';
    if (_last != identity) {
      _last = identity;
      _key = const Uuid().v4();
    }
    state = const AsyncLoading();
    final result = await AsyncValue.guard<void>(() async {
      final repo = ref.read(chatRepositoryProvider);
      if (photo == null) {
        await repo.sendText(
          id,
          body: {'client_message_id': _key, 'body': body},
        );
      } else {
        await repo.sendPhoto(
          id,
          body: {'client_message_id': _key},
          files: {'image': photo},
        );
      }
      _last = null;
    });
    if (!ref.mounted) return false;
    state = result;
    if (!result.hasError) {
      ref.invalidate(threadProvider(id));
      ref.invalidate(inboxProvider);
    }
    return !result.hasError;
  }
}

Batch<Fields> inboxBatch(Payload result) =>
    (items: result.rows.toList(), pages: result.meta['last_page'] as int? ?? 1);
final moreChatsProvider =
    NotifierProvider.autoDispose<MoreChats, PageState<Fields>>(MoreChats.new);

class MoreChats extends Pagination<Fields> {
  @override
  Batch<Fields>? first() => ref.watch(inboxProvider).value?.value;
  @override
  Future<Batch<Fields>> fetch(int page) async => inboxBatch(
    await ref.read(chatRepositoryProvider).conversations(query: {'page': page}),
  );
  @override
  String id(Fields item) => item['id'].toString();
}
