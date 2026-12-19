import 'package:sone_see_yar/shared/models/payload.dart';

import '../../../../core/utils/dto_parse.dart';
import '../entities/featured.dart';

abstract interface class FeaturedRepository {
  Future<Payload> packages({Fields query = const {}});
  Future<Payload> promote(String listing, {Fields body = const {}});
  Future<Payload> mine({Fields query = const {}});
  Future<Payload> offer({Fields query = const {}});
}

extension FeaturedRepositoryTyped on FeaturedRepository {
  Future<FeaturedOffer> fetchOffer() async {
    final payload = await offer();
    return FeaturedOffer.fromJson(payload.data);
  }

  Future<List<FeaturedPackage>> fetchPackages() async {
    final payload = await packages();
    return [
      for (final row in payload.rows) FeaturedPackage.fromJson(row),
    ];
  }

  Future<FeaturedRedeemResult> redeemFeature({
    required String listingId,
    required String requestId,
    required int pointsCost,
    required int durationDays,
    required Object? currentFeatureId,
  }) async {
    final payload = await promote(
      listingId,
      body: {
        'request_id': requestId,
        'points_cost': pointsCost,
        'duration_days': durationDays,
        'current_feature_id': currentFeatureId,
      },
    );
    return FeaturedRedeemResult.fromJson(payload.data);
  }

  Future<({List<FeaturedListing> items, int lastPage})> fetchHistory({
    int page = 1,
  }) async {
    final payload = await mine(query: {'page': page});
    final lastPage = asOptionalInt(payload.meta, 'last_page') ?? 1;
    return (
      items: [
        for (final row in payload.rows) FeaturedListing.fromJson(row),
      ],
      lastPage: lastPage,
    );
  }
}

class FeaturedPackageOrderInput {
  const FeaturedPackageOrderInput({
    required this.packageId,
    required this.listingId,
  });
  final int packageId;
  final String listingId;

  Map<String, dynamic> toJson() => {
    'type': 'featured',
    'featured_package_id': packageId,
    'listing_id': listingId,
  };
}
