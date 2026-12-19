import 'package:sone_see_yar/shared/models/payload.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../shared/models/paged_state.dart';
import '../../../marketplace/data/models/catalog_dto.dart';
import '../../../marketplace/domain/entities/catalog.dart';
import '../entities/shop.dart';

abstract interface class ShopRepository {
  Future<Payload> details(String id, {Fields query = const {}});
  Future<Payload> listings(String shop, {Fields query = const {}});
  Future<Payload> mine({Fields query = const {}});
  Future<Payload> update({Fields body = const {}});
  Future<Payload> uploadLogo({
    Fields body = const {},
    required Map<String, Upload> files,
  });
  Future<Payload> uploadCover({
    Fields body = const {},
    required Map<String, Upload> files,
  });
}

extension ShopRepositoryTyped on ShopRepository {
  Future<Shop?> fetchShop() async {
    final payload = await mine();
    return Shop.fromJson(payload.data);
  }

  Future<Shop> fetchPublicShop(String slug) async {
    final payload = await details(slug);
    final shop = Shop.fromJson(payload.data);
    if (shop == null) {
      throw const AppFailure(FailureKind.notFound, status: 404);
    }
    return shop;
  }

  Future<PagedResult<Listing>> fetchPublicListings(
    String slug, {
    int page = 1,
    int perPage = 20,
  }) async {
    final payload = await listings(
      slug,
      query: {'page': page, 'per_page': perPage},
    );
    try {
      return PagedResult(
        items: [for (final row in payload.rows) row.toListing()],
        meta: PaginationMeta.fromMap(payload.meta),
      );
    } on TypeError {
      throw const AppFailure(FailureKind.invalidResponse);
    }
  }

  Future<({Shop shop, String? message})> saveShop(ShopInput input) async {
    final payload = await update(body: input.toJson());
    return (shop: Shop.fromJson(payload.data)!, message: payload.message);
  }

  Future<({Shop shop, String? message})> uploadShopLogo({
    required String name,
    required List<int> bytes,
  }) async {
    final payload = await uploadLogo(
      files: {'image': (name: name, bytes: bytes)},
    );
    return (shop: Shop.fromJson(payload.data)!, message: payload.message);
  }

  Future<({Shop shop, String? message})> uploadShopCover({
    required String name,
    required List<int> bytes,
  }) async {
    final payload = await uploadCover(
      files: {'image': (name: name, bytes: bytes)},
    );
    return (shop: Shop.fromJson(payload.data)!, message: payload.message);
  }
}

Map<String, dynamic> upgradeShopPayload({
  required String name,
  required String address,
  String? township,
}) => {
  'account_type': 'business',
  'shop': {
    'name': name.trim(),
    'address': address.trim(),
    if (township != null && township.trim().isNotEmpty) 'township': township,
  },
};

Map<String, dynamic> shopUpgradeProfilePayload({
  required String name,
  required String address,
  String? township,
}) => upgradeShopPayload(name: name, address: address, township: township);
