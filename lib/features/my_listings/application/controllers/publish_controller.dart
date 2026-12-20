import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/features/marketplace/application/controllers/storefront.dart';

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/features/categories/application/providers/categories_providers.dart';
import 'package:sone_see_yar/features/locations/application/providers/locations_providers.dart';
import 'package:sone_see_yar/features/system/application/providers/system_providers.dart';
import 'package:sone_see_yar/features/marketplace/application/providers.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

import '../providers/my_listings_providers.dart';
import 'my_listings_controller.dart';
import '../../../profile/application/controllers/profile_controller.dart';

final schemaProvider = StreamProvider.autoDispose
    .family<Snapshot<Fields>, String>((ref, slug) {
      final repo = ref.watch(categoriesRepositoryProvider);
      return cached<Fields>(
        ref,
        'schema.$slug',
        () async => (await repo.details(slug)).object,
        (v) => v as Fields,
        (v) => v,
      );
    }, retry: (_, _) => null);
final townshipsProvider = StreamProvider.autoDispose((ref) {
  final repo = ref.watch(locationsRepositoryProvider);
  return cached<Map<String, String>>(
    ref,
    'townships',
    () async {
      final regions = (await repo.regions()).rows;
      return {
        for (final r in regions)
          for (final d in r['districts'])
            for (final t in d['townships'])
              t['slug'] as String: '${t['name']}, ${d['name']}, ${r['name']}',
      };
    },
    (v) => (v as Map).cast<String, String>(),
    (v) => v,
  );
}, retry: (_, _) => null);
final limitsProvider = FutureProvider.autoDispose((ref) async {
  final data = await ref.watch(systemRepositoryProvider).configuration();
  return data.object['uploads'] as Fields;
}, retry: (_, _) => null);

class Selection extends Notifier<String?> {
  @override
  String? build() => null;
  void choose(String? value) => state = value;
}

final slugProvider = NotifierProvider.autoDispose<Selection, String?>(
  Selection.new,
);
final priceModeProvider = NotifierProvider.autoDispose<Selection, String?>(
  Selection.new,
);
final photosProvider = NotifierProvider.autoDispose<Photos, List<XFile>>(
  Photos.new,
);

class Photos extends Notifier<List<XFile>> {
  @override
  List<XFile> build() => [];
  void cover(int index) {
    if (index <= 0 || index >= state.length) return;
    final items = [...state];
    final chosen = items.removeAt(index);
    items.insert(0, chosen);
    state = items;
  }

  void remove(int i) => state = [...state]..removeAt(i);
  Future<void> pick(int max, int bytes, ImageSource source) async {
    final picker = ImagePicker();
    final space = max - state.length;
    if (space <= 0) return;
    final images = source == ImageSource.camera || space == 1
        ? [
            ?await picker.pickImage(
              source: source,
              maxWidth: 1800,
              maxHeight: 1800,
              imageQuality: 80,
            ),
          ]
        : await picker.pickMultiImage(
            limit: space,
            maxWidth: 1800,
            maxHeight: 1800,
            imageQuality: 80,
          );
    for (final image in images) {
      if (await image.length() > bytes) throw const FormatException();
    }
    if (ref.mounted) state = [...state, ...images].take(max).toList();
  }
}

class RetryKey {
  String? _fingerprint;
  String _value = '';
  String forRequest(Fields body, Iterable<String> paths) {
    final fingerprint = digest(jsonEncode([body, paths.toList()]));
    if (_fingerprint != fingerprint) {
      _fingerprint = fingerprint;
      _value = const Uuid().v4();
    }
    return _value;
  }
}

typedef PublishState = ({
  double progress,
  String? id,
  String? status,
  String? message,
});
final publishProvider =
    AsyncNotifierProvider.autoDispose<Publisher, PublishState?>(Publisher.new);

class Publisher extends AsyncNotifier<PublishState?> {
  final keys = RetryKey();
  String? _submittedId;
  bool submittedHere(String id) => id == _submittedId;
  @override
  PublishState? build() {
    ref.watch(sessionTokenProvider);
    _submittedId = null;
    _busy = false;
    return null;
  }

  bool _busy = false;
  void clearFailure() {
    if (state.hasError && !_busy) state = const AsyncData(null);
  }

  Future<void> submit(Fields body, List<XFile> images) async {
    final scope = ref;
    if (_busy) return;
    _busy = true;
    state = const AsyncLoading();
    final keep = scope.keepAlive();
    final result = await AsyncValue.guard<PublishState?>(() async {
      final repo = scope.read(myListingsRepositoryProvider);
      final uploads = <String, StreamUpload>{};
      for (var i = 0; i < images.length; i++) {
        final file = images[i];
        uploads['images[$i]'] = (
          name: file.name,
          length: await file.length(),
          open: () => file.openRead(),
        );
      }
      if (!scope.mounted) return null;
      final response = await repo.publish(
        body: body,
        files: {},
        streams: uploads,
        idempotencyKey: keys.forRequest(body, images.map((e) => e.path)),
        progress: (sent, total) {
          if (total <= 0 || !scope.mounted) return;
          final fraction = sent / total;
          if (fraction - (state.value?.progress ?? 0) >= .02 || sent == total) {
            state = AsyncData((
              progress: fraction,
              id: null,
              status: 'upload',
              message: null,
            ));
          }
        },
      );
      final item = response.object;
      if (!scope.mounted) return null;
      _submittedId = item['id'] as String?;
      return track(item);
    });
    if (scope.mounted) {
      state = result;
      _busy = false;
    }
    keep.close();
  }

  Future<PublishState?> track(Fields initial) async {
    final scope = ref;
    final repo = scope.read(myListingsRepositoryProvider);
    var item = initial;

    final id = item['id'] as String;
    final store = scope.read(snapshotsProvider);
    final token = scope.read(sessionTokenProvider);
    final key = store.key('publish.current', token);
    if (token != null) {
      try {
        await store.write(key, true, id);
      } catch (_) {
        /* status tracking can continue in memory */
      }
    }

    for (
      int i = 0;
      i < 20 && item['publishing']?['state'] == 'processing';
      i++
    ) {
      if (!scope.mounted) return null;
      state = AsyncData((
        progress: 1.0,
        id: id,
        status: 'processing',
        message: progressText(item['publishing']),
      ));
      await Future<void>.delayed(const Duration(seconds: 3));
      if (!scope.mounted) return null;
      try {
        item = (await repo.details(id)).object;
      } catch (_) {
        break;
      }
    }
    if (scope.mounted) {
      scope.invalidate(myListingsOverviewProvider);
      scope.invalidate(myListingsCountsProvider);
      scope.invalidate(myListingsProvider);
      scope.invalidate(profileOverviewProvider);
      scope.invalidate(listingsProvider);
      scope.invalidate(featuredProvider);
      if (token != null && item['status'] != null) {
        try {
          await store.write(key, true, '');
        } catch (_) {
          /* remote status remains authoritative */
        }
      }
      if (scope.mounted) scope.invalidate(pendingListingProvider);
    }
    return (
      progress: 1.0,
      id: id,
      status:
          (item['status'] ?? item['publishing']?['state'] ?? 'submitted')
              as String,
      message: item['publishing']?['message'] as String?,
    );
  }

  Future<void> resume(String id, {bool retry = false}) async {
    final scope = ref;
    if (_busy) return;
    _busy = true;
    state = AsyncData((
      id: id,
      progress: 1.0,
      status: 'processing',
      message: null,
    ));
    final repo = scope.read(myListingsRepositoryProvider);
    try {
      if (retry) await repo.submit(id);
      if (!scope.mounted) return;
      final data = (await repo.details(id)).object;
      if (!scope.mounted) return;
      final result = await track(data);
      if (scope.mounted) state = AsyncData(result);
    } catch (_) {
      if (scope.mounted) {
        state = AsyncData((
          id: id,
          progress: 1.0,
          status: 'check',
          message: null,
        ));
      }
    } finally {
      _busy = false;
    }
  }
}

String progressText(Fields publishing) {
  final ready = publishing['photos_ready'];
  final total = publishing['photos_total'];
  return [
    if (publishing['message'] != null) publishing['message'],
    if (ready != null && total != null) '$ready / $total',
  ].join(' · ');
}

final pendingListingProvider = FutureProvider.autoDispose<String?>((ref) async {
  final token = ref.watch(sessionTokenProvider);
  if (token == null) return null;
  final store = ref.watch(snapshotsProvider);
  try {
    return await store.read(store.key('publish.current', token), true);
  } catch (_) {
    return null;
  }
}, retry: (_, _) => null);
final processingPhotosProvider = FutureProvider.autoDispose
    .family<List<Fields>, String>((ref, id) async {
      final item = (await ref.watch(myListingsRepositoryProvider).details(id))
          .object;
      return (item['images'] as List? ?? []).whereType<Fields>().toList();
    }, retry: (_, _) => null);
