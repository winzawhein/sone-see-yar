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
  void remove(int i) => state = [...state]..removeAt(i);
  Future<void> pick(int max, int bytes) async {
    final picker = ImagePicker();
    final space = max - state.length;
    if (space <= 0) return;
    final images = space == 1
        ? [
            ?await picker.pickImage(
              source: ImageSource.gallery,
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
  @override
  PublishState? build() => null;
  bool _busy = false;
  Future<void> submit(Fields body, List<XFile> images) async {
    if (_busy) return;
    _busy = true;
    state = const AsyncLoading();
    final repo = ref.read(myListingsRepositoryProvider);
    final result = await AsyncValue.guard<PublishState?>(() async {
      final uploads = <String, StreamUpload>{};
      for (var i = 0; i < images.length; i++) {
        final file = images[i];
        uploads['images[$i]'] = (
          name: file.name,
          length: await file.length(),
          open: () => file.openRead(),
        );
      }
      if (!ref.mounted) return null;
      final response = await repo.publish(
        body: body,
        files: {},
        streams: uploads,
        idempotencyKey: keys.forRequest(body, images.map((e) => e.path)),
        progress: (sent, total) {
          if (total <= 0 || !ref.mounted) return;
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
      var item = response.object;
      final id = item['id'] as String;
      for (
        int i = 0;
        i < 20 && item['publishing']?['state'] == 'processing';
        i++
      ) {
        if (!ref.mounted) return null;
        state = AsyncData((
          progress: 1.0,
          id: id,
          status: 'processing',
          message: item['publishing']['message'] as String?,
        ));
        await Future<void>.delayed(const Duration(seconds: 3));
        if (!ref.mounted) return null;
        try {
          item = (await repo.details(id)).object;
        } catch (_) {
          break;
        }
      }
      if (ref.mounted) {
        ref.invalidate(myListingsOverviewProvider);
        ref.invalidate(listingsProvider);
      }
      return (
        progress: 1.0,
        id: id,
        status:
            (item['status'] ?? item['publishing']?['state'] ?? 'submitted')
                as String,
        message: item['publishing']?['message'] as String?,
      );
    });
    if (ref.mounted) {
      state = result;
      _busy = false;
    }
  }

  bool get busy => _busy;
}
