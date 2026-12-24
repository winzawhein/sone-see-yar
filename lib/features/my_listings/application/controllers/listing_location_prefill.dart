import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/core/validators/phone.dart';

import '../../../auth/application/controllers/current_user_controller.dart';
import '../../../auth/application/providers/auth_providers.dart';
import '../../../locations/application/services/listing_location_cache.dart';
import '../../../shop/application/controllers/shop_controller.dart';

/// Resolves the saved profile/shop location for new listings and caches it
/// locally so posting can still prefill when offline.
final listingLocationPrefillProvider =
    FutureProvider.autoDispose<ListingLocationPrefill?>((ref) async {
      final token = ref.watch(sessionTokenProvider);
      final cache = ref.watch(listingLocationCacheProvider);
      final user = ref.watch(currentUserProvider).value;
      ListingLocationPrefill? prefill;

      if (user == null) {
        prefill = await cache.read(token);
      } else if (user.isBusiness) {
        try {
          final shop = await ref.watch(shopControllerProvider.future);
          prefill = listingLocationPrefillFromShop(shop);
          prefill ??= await cache.read(token);
        } catch (_) {
          prefill = await cache.read(token);
        }
        if ((prefill?.contactPhone ?? '').trim().isEmpty) {
          final phone = normalizeMyanmarPhone(user.phone);
          if (phone != null) {
            prefill = ListingLocationPrefill(
              regionId: prefill?.regionId,
              districtId: prefill?.districtId,
              township: prefill?.township,
              address: prefill?.address ?? '',
              contactPhone: phone,
            );
          }
        }
      } else {
        ListingTownshipMatch? match;
        var regionsUnavailable = false;
        if (user.listingTownshipId != null) {
          try {
            final tree = await ref.read(regionsTreeProvider.future);
            match = findListingTownship(tree, id: user.listingTownshipId);
          } catch (_) {
            regionsUnavailable = true;
          }
        }
        prefill = listingLocationPrefillFromUser(user, match);
        if (match == null && regionsUnavailable) {
          final cached = await cache.read(token);
          final cachedPrefs = await cache.readPreferences(token);
          final cachedId =
              cachedPrefs?.location?.townshipId ?? cachedPrefs?.location?.id;
          if (cached != null &&
              (cachedId == null || cachedId == user.listingTownshipId)) {
            final remoteAddress = (user.listingAddress ?? '').trim();
            prefill = ListingLocationPrefill(
              regionId: cached.regionId,
              districtId: cached.districtId,
              township: cached.township,
              address: remoteAddress.isEmpty ? cached.address : remoteAddress,
              contactPhone: prefill?.contactPhone ?? '',
            );
          }
        }
      }

      if (prefill != null && prefill.hasAny) {
        await cache.write(token, prefill);
      } else if (user != null && !user.isBusiness) {
        await cache.clear(token);
      }
      return prefill;
    });
