import '../../../../core/utils/dto_parse.dart';
import '../../../../shared/models/payload.dart';

class FeaturedOffer {
  const FeaturedOffer({
    required this.pointsBalance,
    required this.pointsCost,
    required this.durationDays,
    required this.freeAvailable,
    this.currentFeatureId,
  });

  final int pointsBalance;
  final int pointsCost;
  final int durationDays;
  final bool freeAvailable;
  final Object? currentFeatureId;

  bool get hasEnoughPoints => pointsBalance >= pointsCost;

  static FeaturedOffer fromJson(Object? raw) {
    final map = asMap(raw, 'featured offer');
    return FeaturedOffer(
      pointsBalance: asInt(map, 'points_balance'),
      pointsCost: asInt(map, 'points_cost'),
      durationDays: asInt(map, 'duration_days'),
      freeAvailable: asBool(map, 'free_available'),
      currentFeatureId: map['current_feature_id'],
    );
  }

  static FeaturedOffer? tryFromDetails(Object? details) {
    if (details is! Fields) return null;
    if (!details.containsKey('points_balance') ||
        !details.containsKey('points_cost') ||
        !details.containsKey('duration_days') ||
        !details.containsKey('free_available')) {
      return null;
    }
    try {
      return fromJson(details);
    } catch (_) {
      return null;
    }
  }

  FeaturedOffer copyWith({int? pointsBalance}) => FeaturedOffer(
    pointsBalance: pointsBalance ?? this.pointsBalance,
    pointsCost: pointsCost,
    durationDays: durationDays,
    freeAvailable: freeAvailable,
    currentFeatureId: currentFeatureId,
  );
}

class FeaturedPackage {
  const FeaturedPackage({
    required this.id,
    required this.name,
    required this.durationDays,
    required this.price,
    required this.priceDisplay,
  });

  final int id;
  final String name;
  final int durationDays;
  final int price;
  final String priceDisplay;

  static FeaturedPackage fromJson(Object? raw) {
    final map = asMap(raw, 'featured package');
    return FeaturedPackage(
      id: asInt(map, 'id'),
      name: asString(map, 'name', label: 'featured package'),
      durationDays: asInt(map, 'duration_days'),
      price: asInt(map, 'price'),
      priceDisplay: asString(map, 'price_display', label: 'featured package'),
    );
  }
}

class FeaturedListing {
  const FeaturedListing({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.source,
    required this.sourceLabel,
    required this.pointsSpent,
    required this.isRunning,
    required this.endedEarly,
    this.listingStatus,
    this.startsAt,
    this.endsAt,
  });

  final int id;
  final String listingId;
  final String listingTitle;
  final String? listingStatus;
  final String source;
  final String sourceLabel;
  final int pointsSpent;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final bool isRunning;
  final bool endedEarly;

  static FeaturedListing fromJson(Object? raw) {
    final map = asMap(raw, 'featured listing');
    final listing = map['listing'] is Fields
        ? map['listing'] as Fields
        : const <String, dynamic>{};
    return FeaturedListing(
      id: asInt(map, 'id'),
      listingId: asString(listing, 'id', label: 'featured listing'),
      listingTitle: asOptionalString(listing, 'title') ?? '',
      listingStatus: asOptionalString(listing, 'status'),
      source: asOptionalString(map, 'source') ?? '',
      sourceLabel: asOptionalString(map, 'source_label') ?? '',
      pointsSpent: asOptionalInt(map, 'points_spent') ?? 0,
      startsAt: asOptionalDate(map, 'starts_at'),
      endsAt: asOptionalDate(map, 'ends_at'),
      isRunning: asBool(map, 'is_running'),
      endedEarly: asBool(map, 'ended_early'),
    );
  }
}

class FeaturedRedeemResult {
  const FeaturedRedeemResult({
    required this.feature,
    required this.pointsBalance,
  });

  final FeaturedListing feature;
  final int pointsBalance;

  static FeaturedRedeemResult fromJson(Object? raw) {
    final map = asMap(raw, 'feature redeem');
    return FeaturedRedeemResult(
      feature: FeaturedListing.fromJson(map['feature']),
      pointsBalance: asInt(map, 'points_balance'),
    );
  }
}
