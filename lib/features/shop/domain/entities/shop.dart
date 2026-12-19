import '../../../../core/utils/dto_parse.dart';
import '../../../../shared/models/payload.dart';
import '../../../auth/domain/entities/current_user.dart';

class ShopLocation {
  const ShopLocation({
    required this.type,
    this.id,
    this.slug,
    this.name,
    this.label,
    this.regionId,
    this.regionSlug,
    this.regionName,
    this.districtId,
    this.districtSlug,
    this.districtName,
    this.townshipId,
    this.townshipSlug,
    this.townshipName,
  });

  final String type;
  final int? id;
  final String? slug;
  final String? name;
  final String? label;
  final int? regionId;
  final String? regionSlug;
  final String? regionName;
  final int? districtId;
  final String? districtSlug;
  final String? districtName;
  final int? townshipId;
  final String? townshipSlug;
  final String? townshipName;

  static ShopLocation? fromJson(Object? raw) {
    if (raw == null) return null;
    final map = asMap(raw, 'shop location');
    final region = map['region'] is Fields
        ? map['region'] as Fields
        : const <String, dynamic>{};
    final district = map['district'] is Fields
        ? map['district'] as Fields
        : const <String, dynamic>{};
    final township = map['township'] is Fields
        ? map['township'] as Fields
        : const <String, dynamic>{};
    return ShopLocation(
      type: asOptionalString(map, 'type') ?? 'township',
      id: asOptionalInt(map, 'id'),
      slug: asOptionalString(map, 'slug'),
      name: asOptionalString(map, 'name'),
      label: asOptionalString(map, 'label'),
      regionId: asOptionalInt(region, 'id'),
      regionSlug: asOptionalString(region, 'slug'),
      regionName: asOptionalString(region, 'name'),
      districtId: asOptionalInt(district, 'id'),
      districtSlug: asOptionalString(district, 'slug'),
      districtName: asOptionalString(district, 'name'),
      townshipId: asOptionalInt(township, 'id'),
      townshipSlug: asOptionalString(township, 'slug'),
      townshipName: asOptionalString(township, 'name'),
    );
  }
}

class Shop {
  const Shop({
    required this.slug,
    required this.name,
    required this.phones,
    required this.isVerified,
    this.logo,
    this.cover,
    this.description,
    this.descriptionTranslations,
    this.location,
    this.address,
    this.openingHours,
    this.facebookUrl,
    this.isPublic,
    this.sellerId,
    this.sellerName,
    this.sellerMemberSince,
    this.activeListingsCount,
    this.phonesHidden = false,
    this.updatedAt,
  });

  final String slug;
  final String name;
  final ImageUrls? logo;
  final ImageUrls? cover;
  final String? description;
  final Map<String, String?>? descriptionTranslations;
  final List<String> phones;
  final ShopLocation? location;
  final String? address;
  final String? openingHours;
  final String? facebookUrl;
  final bool isVerified;
  final bool? isPublic;
  final String? sellerId;
  final String? sellerName;
  final DateTime? sellerMemberSince;
  final int? activeListingsCount;

  /// True when the API omitted phones because the viewer is not allowed to see them.
  final bool phonesHidden;
  final DateTime? updatedAt;

  String? descriptionFor(String locale) {
    final translations = descriptionTranslations;
    if (translations != null) {
      final value = translations[locale];
      if (value != null && value.trim().isNotEmpty) return value;
    }
    return description;
  }

  String? get locationLabel =>
      location?.label ?? location?.townshipName ?? location?.name ?? address;

  static Shop? fromJson(Object? raw) {
    if (raw == null) return null;
    final map = asMap(raw, 'shop');
    final seller = map['seller'] is Fields
        ? map['seller'] as Fields
        : const <String, dynamic>{};
    return Shop(
      slug: asString(map, 'slug', label: 'shop'),
      name: asString(map, 'name', label: 'shop'),
      logo: asOptionalImageUrls(map, 'logo'),
      cover: asOptionalImageUrls(map, 'cover'),
      description: asOptionalString(map, 'description'),
      descriptionTranslations: asOptionalStringMap(
        map['description_translations'],
      ),
      phones: asStringList(map, 'phones'),
      location: ShopLocation.fromJson(map['location']),
      address: asOptionalString(map, 'address'),
      openingHours: asOptionalString(map, 'opening_hours'),
      facebookUrl: asOptionalString(map, 'facebook_url'),
      isVerified: asBool(map, 'is_verified'),
      isPublic: map.containsKey('is_public') && map['is_public'] is bool
          ? map['is_public'] as bool
          : null,
      sellerId: asOptionalString(seller, 'id'),
      sellerName: asOptionalString(seller, 'name'),
      sellerMemberSince: asOptionalDate(seller, 'member_since'),
      activeListingsCount: asOptionalInt(map, 'active_listings_count'),
      phonesHidden: map.containsKey('phones') && map['phones'] == null,
      updatedAt: asOptionalDate(map, 'updated_at'),
    );
  }
}

class ShopInput {
  const ShopInput({
    required this.name,
    this.slug,
    this.descriptionMy,
    this.descriptionEn,
    this.phones = const [],
    this.township,
    this.address,
    this.openingHours,
    this.facebookUrl,
  });

  final String name;
  final String? slug;
  final String? descriptionMy;
  final String? descriptionEn;
  final List<String> phones;
  final String? township;
  final String? address;
  final String? openingHours;
  final String? facebookUrl;

  /// Builds the full-replace `PUT /me/shop` payload.
  Fields toJson() {
    final my = descriptionMy?.trim() ?? '';
    final en = descriptionEn?.trim() ?? '';
    final slugValue = slug?.trim() ?? '';
    final addressValue = address?.trim() ?? '';
    final hoursValue = openingHours?.trim() ?? '';
    final facebookValue = facebookUrl?.trim() ?? '';
    final cleanPhones = phones
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList();
    return {
      'name': name.trim(),
      if (slugValue.isNotEmpty) 'slug': slugValue,
      if (my.isNotEmpty || en.isNotEmpty)
        'description': {
          if (my.isNotEmpty) 'my': my,
          if (en.isNotEmpty) 'en': en,
        }
      else
        'description': null,
      'phones': cleanPhones,
      if (township != null && township!.trim().isNotEmpty)
        'township': township!.trim()
      else
        'township': null,
      if (addressValue.isNotEmpty) 'address': addressValue else 'address': null,
      if (hoursValue.isNotEmpty)
        'opening_hours': hoursValue
      else
        'opening_hours': null,
      if (facebookValue.isNotEmpty)
        'facebook_url': facebookValue
      else
        'facebook_url': null,
    };
  }
}
