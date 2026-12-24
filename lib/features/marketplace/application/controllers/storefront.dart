import 'package:sone_see_yar/features/listings/application/providers/listings_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/features/home/application/providers/home_providers.dart';
import 'package:sone_see_yar/features/locations/application/providers/locations_providers.dart';
import 'package:sone_see_yar/features/favorites/application/providers/favorites_providers.dart';
import 'package:sone_see_yar/features/favorites/application/controllers/favorites_controller.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

import '../../../my_listings/application/providers/my_listings_providers.dart';
import '../../../profile/application/controllers/profile_controller.dart';
import '../../domain/marketplace.dart';
import '../../data/models/catalog_dto.dart';

typedef Highlight = ({
  Listing? listing,
  String? banner,
  String title,
  Uri? link,
});
List<Highlight> highlights(Fields home) {
  final results = <Highlight>[];
  for (final e in (home['featured'] as List? ?? []).whereType<Fields>()) {
    final image = e['cover_image'];
    final item = ({
      ...e,
      'cover_image': {
        'thumb': image?['large'] ?? image?['medium'] ?? image?['thumb'],
      },
    }).toListing();
    results.add((listing: item, banner: null, title: item.title, link: null));
  }
  for (final b in (home['banners'] as List? ?? []).whereType<Fields>()) {
    final url = Uri.tryParse(b['image_url']?.toString() ?? '');
    if (url == null || url.scheme != 'https' || url.host.isEmpty) continue;
    final target = Uri.tryParse(b['link_url']?.toString() ?? '');
    results.add((
      listing: null,
      banner: url.toString(),
      title: b['title']?.toString() ?? '',
      link: target?.scheme == 'https' && target!.host.isNotEmpty
          ? target
          : null,
    ));
  }
  return results;
}

final featuredProvider = StreamProvider.autoDispose((ref) {
  final repo = ref.watch(homeRepositoryProvider);
  return cached<Fields>(
    ref,
    'home.highlights',
    () async {
      final data = (await repo.feed()).object;
      return {'featured': data['featured'], 'banners': data['banners']};
    },
    (v) => v as Fields,
    (v) => v,
  ).map((v) => highlights(v.value));
}, retry: (_, _) => null);
final regionsProvider = FutureProvider.autoDispose((ref) async {
  final rows = (await ref.watch(locationsRepositoryProvider).regions()).rows;
  return {for (final r in rows) r['slug'] as String: r['name'] as String};
}, retry: (_, _) => null);

class Filters extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() => {};
  void apply(Map<String, String> values) => state = Map.unmodifiable(values);
}

final filtersProvider = NotifierProvider<Filters, Map<String, String>>(
  Filters.new,
);

class Likes extends Notifier<Set<String>> {
  final pending = <String>{};
  @override
  Set<String> build() {
    ref.watch(sessionProvider);
    return {};
  }

  Future<void> toggle(Listing item) async {
    final id = item.id;
    if (!pending.add(id)) return;
    final remove = state.contains(id);
    try {
      final repo = ref.read(favoritesRepositoryProvider);
      if (remove) {
        await repo.remove(id);
      } else {
        await repo.add(id);
      }
      if (!ref.mounted) return;
      ref.invalidate(favoritesOverviewProvider);
      ref.invalidate(favoritesControllerProvider);
      ref.invalidate(myListingsCountsProvider);
      ref.invalidate(profileOverviewProvider);
      state = remove ? ({...state}..remove(id)) : {...state, id};
    } finally {
      pending.remove(id);
    }
  }
}

final likesProvider = NotifierProvider<Likes, Set<String>>(Likes.new);

final detailsProvider = StreamProvider.autoDispose
    .family<Snapshot<Fields>, String>((ref, id) {
      final repo = ref.watch(listingsRepositoryProvider);
      return cached<Fields>(
        ref,
        'listing.$id',
        () async => (await repo.details(id)).object,
        (v) => v as Fields,
        (v) => v,
      );
    }, retry: (_, _) => null);
final similarProvider = FutureProvider.autoDispose
    .family<List<Listing>, String>((ref, id) async {
      final result = await ref.watch(listingsRepositoryProvider).similar(id);
      return result.rows.map((item) => item.toListing()).toList();
    }, retry: (_, _) => null);
final contactProvider = FutureProvider.autoDispose.family<Fields, String>(
  (ref, id) async =>
      (await ref.watch(listingsRepositoryProvider).contact(id)).object,
  retry: (_, _) => null,
);
