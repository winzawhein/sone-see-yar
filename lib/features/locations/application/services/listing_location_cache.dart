import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/core/validators/phone.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

import '../../../auth/data/models/region_tree_dto.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../../shop/domain/entities/shop.dart';

class ListingTownshipMatch {
  const ListingTownshipMatch({
    required this.region,
    required this.district,
    required this.township,
  });

  final RegionNode region;
  final DistrictNode district;
  final TownshipNode township;

  int get regionId => region.id;
  int get districtId => district.id;
  int get townshipId => township.id;
  String get townshipSlug => township.slug;

  String get label => [
    township.name,
    district.name,
  ].where((part) => part.trim().isNotEmpty).join(', ');

  ListingLocationPreference get preference => ListingLocationPreference(
    id: township.id,
    slug: township.slug,
    name: township.name,
    label: label,
    regionId: region.id,
    districtId: district.id,
    townshipId: township.id,
  );
}

ListingTownshipMatch? findListingTownship(
  List<RegionNode> tree, {
  int? id,
  String? slug,
}) {
  if (id == null && (slug == null || slug.trim().isEmpty)) return null;
  for (final region in tree) {
    for (final district in region.districts) {
      for (final township in district.townships) {
        if (id != null && township.id == id) {
          return ListingTownshipMatch(
            region: region,
            district: district,
            township: township,
          );
        }
        if (slug != null &&
            slug.trim().isNotEmpty &&
            township.slug == slug.trim()) {
          return ListingTownshipMatch(
            region: region,
            district: district,
            township: township,
          );
        }
      }
    }
  }
  return null;
}

ListingLocationPrefill? listingLocationPrefillFromUser(
  CurrentUser user,
  ListingTownshipMatch? match,
) {
  final address = (user.listingAddress ?? '').trim();
  final contactPhone = user.listingPhonePrivate
      ? ''
      : normalizeMyanmarPhone(user.phone ?? '') ?? '';
  if (match == null && address.isEmpty && contactPhone.isEmpty) return null;
  return ListingLocationPrefill(
    regionId: match?.regionId,
    districtId: match?.districtId,
    township: match?.townshipSlug,
    address: address,
    contactPhone: contactPhone,
  );
}

class ListingLocationPrefill {
  const ListingLocationPrefill({
    this.regionId,
    this.districtId,
    this.township,
    this.address = '',
    this.contactPhone = '',
  });

  final int? regionId;
  final int? districtId;
  final String? township;
  final String address;
  final String contactPhone;

  bool get hasLocation =>
      (township ?? '').trim().isNotEmpty || address.trim().isNotEmpty;

  bool get hasAny =>
      hasLocation ||
      contactPhone.trim().isNotEmpty ||
      regionId != null ||
      districtId != null;

  Fields toJson() => {
    'region_id': regionId,
    'district_id': districtId,
    'township': township,
    'address': address,
    'contact_phone': contactPhone,
  };

  static ListingLocationPrefill? fromJson(Object? raw) {
    if (raw is! Fields) return null;
    final regionId = raw['region_id'];
    final districtId = raw['district_id'];
    return ListingLocationPrefill(
      regionId: regionId is num ? regionId.toInt() : null,
      districtId: districtId is num ? districtId.toInt() : null,
      township: raw['township'] is String ? raw['township'] as String : null,
      address: raw['address'] is String ? raw['address'] as String : '',
      contactPhone: raw['contact_phone'] is String
          ? raw['contact_phone'] as String
          : '',
    );
  }
}

ListingLocationPrefill? listingLocationPrefillFromPreferences(
  ListingPreferences? preferences,
) {
  if (preferences == null || !preferences.hasLocation) return null;
  final location = preferences.location;
  return ListingLocationPrefill(
    regionId: location?.regionId,
    districtId: location?.districtId,
    township: location?.townshipSlug,
    address: (preferences.address ?? '').trim(),
  );
}

ListingLocationPrefill? listingLocationPrefillFromShop(Shop? shop) {
  if (shop == null) return null;
  final location = shop.location;
  final phone = shop.phones.isEmpty
      ? null
      : normalizeMyanmarPhone(shop.phones.first);
  final prefill = ListingLocationPrefill(
    regionId: location?.regionId,
    districtId: location?.districtId,
    township: location?.townshipSlug,
    address: (shop.address ?? '').trim(),
    contactPhone: phone ?? '',
  );
  return prefill.hasAny ? prefill : null;
}

int? _intOrNull(Object? raw) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return null;
}

String? _stringOrNull(Object? raw) {
  if (raw is String && raw.isNotEmpty) return raw;
  return null;
}

Fields _preferencesToJson(ListingPreferences preferences) {
  final location = preferences.location;
  return {
    'location': location == null
        ? null
        : {
            'id': location.id,
            'slug': location.slug,
            'name': location.name,
            'label': location.label,
            'region_id': location.regionId,
            'district_id': location.districtId,
            'township_id': location.townshipId,
          },
    'address': preferences.address,
    'location_private': preferences.locationPrivate,
    'phone_private': preferences.phonePrivate,
  };
}

ListingPreferences? _preferencesFromJson(Object? raw) {
  if (raw is! Fields) return null;
  final locationRaw = raw['location'];
  ListingLocationPreference? location;
  if (locationRaw is Fields) {
    final id = _intOrNull(locationRaw['id']);
    location = ListingLocationPreference(
      id: id,
      slug: _stringOrNull(locationRaw['slug']),
      name: _stringOrNull(locationRaw['name']),
      label: _stringOrNull(locationRaw['label']),
      regionId: _intOrNull(locationRaw['region_id']),
      districtId: _intOrNull(locationRaw['district_id']),
      townshipId: _intOrNull(locationRaw['township_id']) ?? id,
    );
  }
  return ListingPreferences(
    location: location,
    address: _stringOrNull(raw['address']),
    locationPrivate: raw['location_private'] == true,
    phonePrivate: raw['phone_private'] == true,
  );
}

final listingLocationCacheProvider = Provider<ListingLocationCache>(
  (ref) => ListingLocationCache(ref.watch(snapshotsProvider)),
);

class ListingLocationCache {
  const ListingLocationCache(this._store);

  final Snapshots _store;

  String _key(String token) => _store.key('profile.listing_location', token);

  String _preferencesKey(String token) =>
      _store.key('profile.listing_preferences', token);

  Future<ListingLocationPrefill?> read(String? token) async {
    if (token == null || token.isEmpty) return null;
    try {
      final raw = await _store.read(_key(token), false);
      if (raw == null || raw.isEmpty) return null;
      return ListingLocationPrefill.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String? token, ListingLocationPrefill? prefill) async {
    if (token == null || token.isEmpty) return;
    if (prefill == null || !prefill.hasAny) {
      await clear(token);
      return;
    }
    try {
      await _store.write(_key(token), false, jsonEncode(prefill.toJson()));
    } catch (_) {
      /* Local cache is a convenience; remote profile remains authoritative. */
    }
  }

  Future<ListingPreferences?> readPreferences(String? token) async {
    if (token == null || token.isEmpty) return null;
    try {
      final raw = await _store.read(_preferencesKey(token), false);
      if (raw == null || raw.isEmpty) return null;
      return _preferencesFromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Future<void> writePreferences(
    String? token,
    ListingPreferences? preferences,
  ) async {
    if (token == null || token.isEmpty) return;
    final isEmpty =
        preferences == null ||
        (!preferences.hasLocation &&
            !preferences.locationPrivate &&
            !preferences.phonePrivate);
    if (isEmpty) {
      await clearPreferences(token);
      await clear(token);
      return;
    }
    try {
      await _store.write(
        _preferencesKey(token),
        false,
        jsonEncode(_preferencesToJson(preferences)),
      );
      await write(token, listingLocationPrefillFromPreferences(preferences));
    } catch (_) {
      /* Local settings are a convenience when the API has no endpoint yet. */
    }
  }

  Future<void> clearPreferences(String? token) async {
    if (token == null || token.isEmpty) return;
    try {
      await _store.write(_preferencesKey(token), false, '');
    } catch (_) {
      /* Nothing else to do when local storage is unavailable. */
    }
  }

  Future<void> clear(String? token) async {
    if (token == null || token.isEmpty) return;
    try {
      await _store.write(_key(token), false, '');
    } catch (_) {
      /* Nothing else to do when local storage is unavailable. */
    }
  }
}
