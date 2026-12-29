import '../../../../core/utils/dto_parse.dart';
import '../../../../shared/models/payload.dart';
import '../../../auth/domain/entities/current_user.dart';

enum MyListingStatus {
  active,
  expired,
  sold,
  inactive,
  removed,
  unknown;

  static MyListingStatus parse(Object? raw) => switch (raw) {
    'active' => active,
    'expired' => expired,
    'sold' => sold,
    'inactive' => inactive,
    'removed' => removed,
    _ => unknown,
  };
}

class ListingImageRef {
  const ListingImageRef({
    this.id,
    this.status,
    this.thumb,
    this.medium,
    this.large,
    this.width,
    this.height,
  });

  final String? id;
  final String? status;
  final String? thumb;
  final String? medium;
  final String? large;
  final int? width;
  final int? height;

  String? get bestThumb => thumb ?? medium ?? large;

  static ListingImageRef? fromJson(Object? raw) {
    if (raw == null) return null;
    final map = asMap(raw, 'listing image');
    return ListingImageRef(
      id: asOptionalString(map, 'id'),
      status: asOptionalString(map, 'status'),
      thumb: asOptionalString(map, 'thumb'),
      medium: asOptionalString(map, 'medium'),
      large: asOptionalString(map, 'large'),
      width: asOptionalInt(map, 'width'),
      height: asOptionalInt(map, 'height'),
    );
  }
}

class MyListingPublishing {
  const MyListingPublishing({
    required this.state,
    required this.photosReady,
    required this.photosTotal,
    this.errorCode,
    this.message,
  });

  final String state;
  final int photosReady;
  final int photosTotal;
  final String? errorCode;
  final String? message;

  bool get isProcessing => state == 'processing';
  bool get isFailed => state == 'failed';

  static MyListingPublishing? fromJson(Object? raw) {
    if (raw == null) return null;
    final map = asMap(raw, 'publishing');
    return MyListingPublishing(
      state: asOptionalString(map, 'state') ?? 'processing',
      photosReady: asOptionalInt(map, 'photos_ready') ?? 0,
      photosTotal: asOptionalInt(map, 'photos_total') ?? 0,
      errorCode: asOptionalString(map, 'error_code'),
      message: asOptionalString(map, 'message'),
    );
  }
}

class MyListingCan {
  const MyListingCan({
    this.edit = false,
    this.publish = false,
    this.markSold = false,
    this.deactivate = false,
    this.activate = false,
    this.renew = false,
    this.feature = false,
    this.delete = false,
  });

  final bool edit;
  final bool publish;
  final bool markSold;
  final bool deactivate;
  final bool activate;
  final bool renew;
  final bool feature;
  final bool delete;

  static MyListingCan fromJson(Object? raw) {
    if (raw is! Fields) return const MyListingCan();
    return MyListingCan(
      edit: asBool(raw, 'edit'),
      publish: asBool(raw, 'publish'),
      markSold: asBool(raw, 'mark_sold'),
      deactivate: asBool(raw, 'deactivate'),
      activate: asBool(raw, 'activate'),
      renew: asBool(raw, 'renew'),
      feature: asBool(raw, 'feature'),
      delete: asBool(raw, 'delete', fallback: true),
    );
  }
}

class MyListing {
  const MyListing({
    required this.id,
    required this.title,
    required this.status,
    required this.statusLabel,
    required this.can,
    this.slug,
    this.url,
    this.description,
    this.price,
    this.priceDisplay,
    this.priceType,
    this.priceTypeLabel,
    this.condition,
    this.conditionLabel,
    this.statusReason,
    this.publishing,
    this.categoryName,
    this.categorySlug,
    this.locationLabel,
    this.townshipName,
    this.address,
    this.contactPhone,
    this.images = const [],
    this.coverImage,
    this.viewsCount = 0,
    this.contactsCount = 0,
    this.chatsCount = 0,
    this.inquiriesCount = 0,
    this.favoritesCount = 0,
    this.submittedAt,
    this.approvedAt,
    this.isFeatured = false,
    this.featuredUntil,
    this.inactiveReason,
    this.soldAt,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String? slug;
  final String? url;
  final String title;
  final String? description;
  final int? price;
  final String? priceDisplay;
  final String? priceType;
  final String? priceTypeLabel;
  final String? condition;
  final String? conditionLabel;
  final MyListingStatus status;
  final String statusLabel;
  final String? statusReason;
  final MyListingPublishing? publishing;
  final String? categoryName;
  final String? categorySlug;
  final String? locationLabel;
  final String? townshipName;
  final String? address;
  final String? contactPhone;
  final List<ListingImageRef> images;
  final ListingImageRef? coverImage;
  final int viewsCount;
  final int contactsCount;
  final int chatsCount;
  final int inquiriesCount;
  final int favoritesCount;
  final DateTime? submittedAt;
  final DateTime? approvedAt;
  final bool isFeatured;
  final DateTime? featuredUntil;
  final String? inactiveReason;
  final DateTime? soldAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final MyListingCan can;

  bool get isPublishing => publishing?.isProcessing == true;
  bool get isPublishFailed => publishing?.isFailed == true;
  String? get coverThumb => coverImage?.bestThumb;

  String? get locationLine {
    final parts = <String>[];
    if (categoryName != null && categoryName!.isNotEmpty) {
      parts.add(categoryName!);
    }
    final location = townshipName ?? locationLabel;
    if (location != null && location.isNotEmpty) parts.add(location);
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static MyListing fromJson(Object? raw) {
    final map = asMap(raw, 'my listing');
    final category = map['category'] is Fields
        ? map['category'] as Fields
        : const <String, dynamic>{};
    final location = map['location'] is Fields
        ? map['location'] as Fields
        : const <String, dynamic>{};
    final township = location['township'] is Fields
        ? location['township'] as Fields
        : const <String, dynamic>{};
    final reason = map['status_reason'];
    final reasonMap = reason is Fields ? reason : const <String, dynamic>{};
    final images = asMapList(
      map['images'],
      'listing images',
    ).map(ListingImageRef.fromJson).whereType<ListingImageRef>().toList();
    final cover =
        ListingImageRef.fromJson(map['cover_image']) ??
        (images.isEmpty ? null : images.first);
    return MyListing(
      id: asString(map, 'id', label: 'listing'),
      slug: asOptionalString(map, 'slug'),
      url: asOptionalString(map, 'url'),
      title: asString(map, 'title', label: 'listing'),
      description: asOptionalString(map, 'description'),
      price: asOptionalInt(map, 'price'),
      priceDisplay: asOptionalString(map, 'price_display'),
      priceType: asOptionalString(map, 'price_type'),
      priceTypeLabel: asOptionalString(map, 'price_type_label'),
      condition: asOptionalString(map, 'condition'),
      conditionLabel: asOptionalString(map, 'condition_label'),
      status: MyListingStatus.parse(map['status']),
      statusLabel: asOptionalString(map, 'status_label') ?? '',
      statusReason: asOptionalString(reasonMap, 'reason'),
      publishing: MyListingPublishing.fromJson(map['publishing']),
      categoryName: asOptionalString(category, 'name'),
      categorySlug: asOptionalString(category, 'slug'),
      locationLabel: asOptionalString(location, 'label'),
      townshipName: asOptionalString(township, 'name'),
      address: asOptionalString(map, 'address'),
      contactPhone: asOptionalString(map, 'contact_phone'),
      images: images,
      coverImage: cover,
      viewsCount: asOptionalInt(map, 'views_count') ?? 0,
      contactsCount: asOptionalInt(map, 'contacts_count') ?? 0,
      chatsCount: asOptionalInt(map, 'chats_count') ?? 0,
      inquiriesCount: asOptionalInt(map, 'inquiries_count') ?? 0,
      favoritesCount: asOptionalInt(map, 'favorites_count') ?? 0,
      submittedAt: asOptionalDate(map, 'submitted_at'),
      approvedAt: asOptionalDate(map, 'approved_at'),
      isFeatured: asBool(map, 'is_featured'),
      featuredUntil: asOptionalDate(map, 'featured_until'),
      inactiveReason: asOptionalString(map, 'inactive_reason'),
      soldAt: asOptionalDate(map, 'sold_at'),
      createdAt: asOptionalDate(map, 'created_at'),
      updatedAt: asOptionalDate(map, 'updated_at'),
      can: MyListingCan.fromJson(map['can']),
    );
  }
}

class SellerBuyerConversation {
  const SellerBuyerConversation({
    required this.id,
    required this.buyerName,
    this.phone,
    this.listingId,
    this.listingTitle,
  });

  final String id;
  final String buyerName;
  final String? phone;
  final String? listingId;
  final String? listingTitle;

  static List<SellerBuyerConversation> listFromPayload(
    Payload payload, {
    required String listingId,
  }) {
    final result = <SellerBuyerConversation>[];
    for (final map in payload.rows) {
      final other = map['other_user'] is Fields
          ? map['other_user'] as Fields
          : const <String, dynamic>{};
      final idOfPeer = other['id']?.toString();
      // Legacy conversations without a peer ID belong to one listing only.
      if (idOfPeer == null || idOfPeer.isEmpty) {
        final card = map['listing'];
        if (map['role'] != 'seller' ||
            card is! Fields ||
            card['id'] != listingId) {
          continue;
        }
      }
      final id = asOptionalString(map, 'id');
      if (id == null) continue;
      result.add(
        SellerBuyerConversation(
          id: id,
          buyerName: asOptionalString(other, 'name') ?? 'Buyer',
          phone: other['phone']?.toString(),
          listingId: listingId,
        ),
      );
    }
    return result;
  }
}

class FavoriteListingCard {
  const FavoriteListingCard({
    required this.id,
    required this.title,
    required this.isSold,
    required this.isFavorited,
    this.slug,
    this.url,
    this.price,
    this.priceDisplay,
    this.priceTypeLabel,
    this.conditionLabel,
    this.categoryName,
    this.locationLabel,
    this.coverImage,
    this.isFeatured = false,
    this.postedAt,
  });

  final String id;
  final String? slug;
  final String? url;
  final String title;
  final int? price;
  final String? priceDisplay;
  final String? priceTypeLabel;
  final String? conditionLabel;
  final bool isSold;
  final bool isFavorited;
  final String? categoryName;
  final String? locationLabel;
  final ListingImageRef? coverImage;
  final bool isFeatured;
  final DateTime? postedAt;

  String? get coverThumb => coverImage?.bestThumb;

  static FavoriteListingCard fromJson(Object? raw) {
    final map = asMap(raw, 'favorite listing');
    final category = map['category'] is Fields
        ? map['category'] as Fields
        : const <String, dynamic>{};
    final location = map['location'] is Fields
        ? map['location'] as Fields
        : const <String, dynamic>{};
    return FavoriteListingCard(
      id: asString(map, 'id', label: 'favorite listing'),
      slug: asOptionalString(map, 'slug'),
      url: asOptionalString(map, 'url'),
      title: asString(map, 'title', label: 'favorite listing'),
      price: asOptionalInt(map, 'price'),
      priceDisplay: asOptionalString(map, 'price_display'),
      priceTypeLabel: asOptionalString(map, 'price_type_label'),
      conditionLabel: asOptionalString(map, 'condition_label'),
      isSold: asBool(map, 'is_sold'),
      isFavorited: asBool(map, 'is_favorited', fallback: true),
      categoryName: asOptionalString(category, 'name'),
      locationLabel: asOptionalString(location, 'label'),
      coverImage: ListingImageRef.fromJson(map['cover_image']),
      isFeatured: asBool(map, 'is_featured'),
      postedAt: asOptionalDate(map, 'posted_at'),
    );
  }
}

class FavoriteItem {
  const FavoriteItem({
    required this.isAvailable,
    required this.listing,
    this.favoritedAt,
  });

  final DateTime? favoritedAt;
  final bool isAvailable;
  final FavoriteListingCard listing;

  static FavoriteItem fromJson(Object? raw) {
    final map = asMap(raw, 'favorite');
    return FavoriteItem(
      favoritedAt: asOptionalDate(map, 'favorited_at'),
      isAvailable: asBool(map, 'is_available', fallback: true),
      listing: FavoriteListingCard.fromJson(map['listing']),
    );
  }
}

/// A confirmed purchase from `GET /me/listings?status=purchased` (the public listing-card shape).
class PurchasedListing {
  const PurchasedListing({
    required this.id,
    required this.title,
    required this.isSold,
    required this.isFavorited,
    this.slug,
    this.url,
    this.price,
    this.priceDisplay,
    this.priceTypeLabel,
    this.conditionLabel,
    this.categoryName,
    this.locationLabel,
    this.coverImage,
    this.isFeatured = false,
    this.postedAt,
  });

  final String id;
  final String? slug;
  final String? url;
  final String title;
  final int? price;
  final String? priceDisplay;
  final String? priceTypeLabel;
  final String? conditionLabel;
  final bool isSold;
  final bool isFavorited;
  final String? categoryName;
  final String? locationLabel;
  final ListingImageRef? coverImage;
  final bool isFeatured;
  final DateTime? postedAt;

  String? get coverThumb => coverImage?.bestThumb;

  String get priceText =>
      priceDisplay?.isNotEmpty == true ? priceDisplay! : priceTypeLabel ?? '';

  String get metaLine => [
    if (categoryName != null && categoryName!.isNotEmpty) categoryName!,
    if (locationLabel != null && locationLabel!.isNotEmpty) locationLabel!,
  ].join(' · ');

  static PurchasedListing fromJson(Object? raw) {
    final map = asMap(raw, 'purchased listing');
    final category = map['category'] is Fields
        ? map['category'] as Fields
        : const <String, dynamic>{};
    final location = map['location'] is Fields
        ? map['location'] as Fields
        : const <String, dynamic>{};
    return PurchasedListing(
      id: asString(map, 'id', label: 'purchased listing'),
      slug: asOptionalString(map, 'slug'),
      url: asOptionalString(map, 'url'),
      title: asString(map, 'title', label: 'purchased listing'),
      price: asOptionalInt(map, 'price'),
      priceDisplay: asOptionalString(map, 'price_display'),
      priceTypeLabel: asOptionalString(map, 'price_type_label'),
      conditionLabel: asOptionalString(map, 'condition_label'),
      isSold: asBool(map, 'is_sold'),
      isFavorited: asBool(map, 'is_favorited'),
      categoryName: asOptionalString(category, 'name'),
      locationLabel: asOptionalString(location, 'label'),
      coverImage: ListingImageRef.fromJson(map['cover_image']),
      isFeatured: asBool(map, 'is_featured'),
      postedAt: asOptionalDate(map, 'posted_at'),
    );
  }
}

/// Re-exported helper for compatibility with tests.
ImageUrls? listingImageUrls(ListingImageRef? image) => image == null
    ? null
    : ImageUrls(thumb: image.thumb, medium: image.medium, large: image.large);
