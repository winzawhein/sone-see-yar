import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/features/home/application/providers/home_providers.dart';
import 'package:sone_see_yar/features/locations/application/providers/locations_providers.dart';
import 'package:sone_see_yar/features/favorites/application/providers/favorites_providers.dart';
import 'package:sone_see_yar/features/favorites/application/controllers/favorites_controller.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

import '../../domain/marketplace.dart';
import '../../data/models/catalog_dto.dart';

final featuredProvider = StreamProvider.autoDispose((ref) {
  final repo = ref.watch(homeRepositoryProvider);
  return cached<List<Fields>>(
    ref,
    'featured',
    () async {
      final home = (await repo.feed()).object;
      final rows = home["featured"];
      return (rows as List).cast<Fields>().take(5).toList();
    },
    (v) => (v as List).cast<Fields>(),
    (v) => v,
  ).map(
    (result) => result.value
        .map(
          (e) => ({
            ...e,
            'cover_image': {
              'thumb':
                  e['cover_image']?['large'] ??
                  e['cover_image']?['medium'] ??
                  e['cover_image']?['thumb'],
            },
          }).toListing(),
        )
        .toList(),
  );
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
      state = remove ? ({...state}..remove(id)) : {...state, id};
    } finally {
      pending.remove(id);
    }
  }
}

final likesProvider = NotifierProvider<Likes, Set<String>>(Likes.new);
