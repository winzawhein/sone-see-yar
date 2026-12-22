import 'chat_presence.dart';
import '../../../system/application/controllers/system_controller.dart';

import 'package:sone_see_yar/features/auth/application/controllers/current_user_controller.dart';
import 'package:sone_see_yar/features/system/application/providers/system_providers.dart';

import 'package:sone_see_yar/core/services/session.dart';

import '../../data/chat_socket.dart';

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
            'listing':
                data.first.object['last_shared_listing'] ??
                data.first.object['last_opened_listing'] ??
                data.first.object['listing'],
            'listings': data.first.object['listings'],
            'last_opened_listing': data.first.object['last_opened_listing'],
            'last_shared_listing': data.first.object['last_shared_listing'],
            'other': data.first.object['other_user'],
            'blocked': data.first.object['is_blocked_by_me'] == true,
            'reason': data.first.object['read_only_reason'],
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
  void merge(Iterable<Fields> items) {
    final rows = {
      for (final row in [...state.rows, ...items]) row['id']: row,
    }.values.toList();
    state = (rows: rows, busy: state.busy, end: state.end, failed: false);
  }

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
          rows: [...result.rows, ...state.rows],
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
  Future<bool> send(String body, {Upload? photo, String? listingId}) async {
    if (state.isLoading || (body.isEmpty && photo == null)) return false;
    final identity = photo == null
        ? 'text:$listingId:$body'
        : 'photo:$listingId:${photo.name}:${photo.bytes.length}';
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
          body: {
            'listing_id': ?listingId,
            'client_message_id': _key,
            'body': body,
          },
        );
      } else {
        await repo.sendPhoto(
          id,
          body: {'listing_id': ?listingId, 'client_message_id': _key},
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

final chatEventsProvider = StreamProvider.autoDispose<ChatEvent>((ref) {
  if (ref.watch(sessionTokenProvider) == null ||
      !ref.watch(chatForegroundProvider) ||
      !ref.watch(chatEnabledProvider)) {
    return const Stream.empty();
  }
  final thread = ref.watch(activeChatProvider);
  final user = ref.watch(currentUserProvider.select((a) => a.value?.id));
  final online = ref.watch(onlineProvider.select((a) => a.value != false));
  if (user == null || !online) {
    return const Stream.empty();
  }
  final config = ref.watch(systemRepositoryProvider);
  final socket = ChatSocket(ref.watch(chatRepositoryProvider));
  ref.onDispose(socket.close);
  return config.configuration().asStream().asyncExpand(
    (v) => socket.listen(v.object['realtime'] as Fields? ?? {}, user, thread),
  );
}, retry: (_, _) => null);
final unreadProvider = FutureProvider.autoDispose<int>((ref) async {
  if (ref.watch(sessionTokenProvider) == null) return 0;
  final result = await ref.watch(chatRepositoryProvider).unreadCount();
  return result.object['unread_count'] as int? ?? 0;
}, retry: (_, _) => null);
final blockedProvider = FutureProvider.autoDispose(
  (ref) async =>
      (await ref.watch(chatRepositoryProvider).blocked()).rows.toList(),
  retry: (_, _) => null,
);
