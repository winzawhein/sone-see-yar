import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/validators/phone.dart';
import '../../../../shared/models/payload.dart';
import '../../../auth/data/models/region_tree_dto.dart';
import '../../../locations/application/services/listing_location_cache.dart';
import 'publish_controller.dart';

enum PublishStep { category, details, fields, location, photos }

const _unchanged = Object();

const _priceTypes = {'fixed', 'negotiable', 'contact_for_price'};
const _conditions = {'new', 'used'};
const _categoriesWithoutRequiredPhotos = {'jobs', 'services'};

List<Fields> categoryAttributes(Fields? schema) {
  final raw = schema?['attributes'];
  if (raw is! List) return const [];
  return raw.whereType<Fields>().toList(growable: false);
}

bool categoryRequiresPhotos(String? slug) =>
    slug != null && !_categoriesWithoutRequiredPhotos.contains(slug);

class PublishWizardState {
  const PublishWizardState({
    this.step = PublishStep.category,
    this.category,
    this.title = '',
    this.description = '',
    this.priceType = 'fixed',
    this.price = '',
    this.condition,
    this.attributes = const {},
    this.regionId,
    this.districtId,
    this.township,
    this.address = '',
    this.contactPhone = '',
    this.phoneEdited = false,
    this.errors = const {},
  });

  final PublishStep step;
  final String? category;
  final String title;
  final String description;
  final String priceType;
  final String price;
  final String? condition;
  final Map<String, Object?> attributes;
  final int? regionId;
  final int? districtId;
  final String? township;
  final String address;
  final String contactPhone;
  final bool phoneEdited;
  final Map<String, String> errors;

  PublishWizardState copyWith({
    PublishStep? step,
    Object? category = _unchanged,
    String? title,
    String? description,
    String? priceType,
    String? price,
    Object? condition = _unchanged,
    Map<String, Object?>? attributes,
    Object? regionId = _unchanged,
    Object? districtId = _unchanged,
    Object? township = _unchanged,
    String? address,
    String? contactPhone,
    bool? phoneEdited,
    Map<String, String>? errors,
  }) => PublishWizardState(
    step: step ?? this.step,
    category: identical(category, _unchanged)
        ? this.category
        : category as String?,
    title: title ?? this.title,
    description: description ?? this.description,
    priceType: priceType ?? this.priceType,
    price: price ?? this.price,
    condition: identical(condition, _unchanged)
        ? this.condition
        : condition as String?,
    attributes: attributes ?? this.attributes,
    regionId: identical(regionId, _unchanged)
        ? this.regionId
        : regionId as int?,
    districtId: identical(districtId, _unchanged)
        ? this.districtId
        : districtId as int?,
    township: identical(township, _unchanged)
        ? this.township
        : township as String?,
    address: address ?? this.address,
    contactPhone: contactPhone ?? this.contactPhone,
    phoneEdited: phoneEdited ?? this.phoneEdited,
    errors: errors ?? this.errors,
  );
}

final publishWizardProvider =
    NotifierProvider.autoDispose<PublishWizard, PublishWizardState>(
      PublishWizard.new,
    );

class PublishWizard extends Notifier<PublishWizardState> {
  @override
  PublishWizardState build() => const PublishWizardState();

  void _edit(PublishWizardState next) {
    state = next;
    ref.read(publishProvider.notifier).clearFailure();
  }

  Map<String, String> _without(
    String field, [
    Iterable<String> more = const [],
  ]) {
    if (!state.errors.containsKey(field) &&
        !more.any(state.errors.containsKey)) {
      return state.errors;
    }
    final next = Map<String, String>.of(state.errors);
    next.remove(field);
    for (final key in more) {
      next.remove(key);
    }
    return next;
  }

  void selectCategory(String slug) {
    final changed = state.category != slug;
    _edit(
      state.copyWith(
        category: slug,
        attributes: changed ? const {} : state.attributes,
        condition: changed ? null : state.condition,
        errors: const {},
      ),
    );
  }

  /// Selects a category and moves straight to the details step.
  void chooseCategory(String slug) {
    if (slug.isEmpty) return;
    final changed = state.category != slug;
    _edit(
      state.copyWith(
        step: PublishStep.details,
        category: slug,
        attributes: changed ? const {} : state.attributes,
        condition: changed ? null : state.condition,
        errors: const {},
      ),
    );
  }

  void setTitle(String value) =>
      _edit(state.copyWith(title: value, errors: _without('title')));

  void setDescription(String value) => _edit(
    state.copyWith(description: value, errors: _without('description')),
  );

  void setPriceType(String value) => _edit(
    state.copyWith(
      priceType: value,
      errors: _without('price_type', const ['price']),
    ),
  );

  void setPrice(String value) =>
      _edit(state.copyWith(price: value, errors: _without('price')));

  void setCondition(String? value) =>
      _edit(state.copyWith(condition: value, errors: _without('condition')));

  void setAttribute(String key, Object? value) {
    final attributes = Map<String, Object?>.of(state.attributes);
    final empty =
        value == null ||
        value is String && value.trim().isEmpty ||
        value is Iterable && value.isEmpty;
    if (empty) {
      attributes.remove(key);
    } else {
      attributes[key] = value is String ? value.trim() : value;
    }
    _edit(
      state.copyWith(
        attributes: Map.unmodifiable(attributes),
        errors: _without('attr.$key'),
      ),
    );
  }

  void setRegion(int? id) {
    if (state.regionId == id) return;
    _edit(
      state.copyWith(
        regionId: id,
        districtId: null,
        township: null,
        errors: _without('township'),
      ),
    );
  }

  void setDistrict(int? id) {
    if (state.districtId == id) return;
    _edit(
      state.copyWith(
        districtId: id,
        township: null,
        errors: _without('township'),
      ),
    );
  }

  void setTownship(String? slug) => _edit(
    state.copyWith(
      township: slug == null || slug.isEmpty ? null : slug,
      errors: _without('township'),
    ),
  );

  void setAddress(String value) =>
      _edit(state.copyWith(address: value, errors: _without('address')));

  void setContactPhone(String value) => _edit(
    state.copyWith(
      contactPhone: value,
      phoneEdited: true,
      errors: _without('contact_phone'),
    ),
  );

  void clearError(String field) {
    if (!state.errors.containsKey(field)) return;
    state = state.copyWith(errors: _without(field));
  }

  void requirePhotos() {
    state = state.copyWith(
      errors: {...state.errors, 'photos': 'photos_required'},
    );
  }

  bool advance({Fields? schema}) {
    switch (state.step) {
      case PublishStep.category:
        if (state.category == null || state.category!.isEmpty) {
          state = state.copyWith(errors: const {'category': 'required'});
          return false;
        }
        state = state.copyWith(step: PublishStep.details, errors: const {});
        return true;
      case PublishStep.details:
        if (schema == null) return false;
        final errors = _validateDetails(schema);
        if (errors.isNotEmpty) {
          state = state.copyWith(errors: errors);
          return false;
        }
        state = state.copyWith(
          step: categoryAttributes(schema).isNotEmpty
              ? PublishStep.fields
              : PublishStep.location,
          errors: const {},
        );
        return true;
      case PublishStep.fields:
        if (schema == null) return false;
        final errors = _validateFields(schema);
        if (errors.isNotEmpty) {
          state = state.copyWith(errors: errors);
          return false;
        }
        state = state.copyWith(step: PublishStep.location, errors: const {});
        return true;
      case PublishStep.location:
        final errors = _validateLocation();
        if (errors.isNotEmpty) {
          state = state.copyWith(errors: errors);
          return false;
        }
        state = state.copyWith(step: PublishStep.photos, errors: const {});
        return true;
      case PublishStep.photos:
        return true;
    }
  }

  /// Moves to the previous step. Returns false on the first step so the page
  /// can leave the flow.
  bool back({Fields? schema}) {
    final previous = switch (state.step) {
      PublishStep.category => null,
      PublishStep.details => PublishStep.category,
      PublishStep.fields => PublishStep.details,
      PublishStep.location =>
        categoryAttributes(schema).isNotEmpty
            ? PublishStep.fields
            : PublishStep.details,
      PublishStep.photos => PublishStep.location,
    };
    if (previous == null) return false;
    state = state.copyWith(step: previous, errors: const {});
    return true;
  }

  void reset() {
    state = const PublishWizardState();
  }

  /// Fills empty location fields from the saved profile/shop location without
  /// overwriting anything the seller already entered.
  void applyPrefill(ListingLocationPrefill? prefill) {
    if (prefill == null) return;
    final regionId = state.regionId ?? prefill.regionId;
    final districtId = state.districtId ?? prefill.districtId;
    final township = state.township ?? prefill.township;
    final address = state.address.trim().isEmpty
        ? prefill.address
        : state.address;
    final contactPhone = !state.phoneEdited && state.contactPhone.trim().isEmpty
        ? prefill.contactPhone
        : state.contactPhone;
    if (regionId == state.regionId &&
        districtId == state.districtId &&
        township == state.township &&
        address == state.address &&
        contactPhone == state.contactPhone) {
      return;
    }
    _edit(
      state.copyWith(
        regionId: regionId,
        districtId: districtId,
        township: township,
        address: address,
        contactPhone: contactPhone,
      ),
    );
  }

  /// Seeds the wizard from `GET /me/listings/{id}` for editing.
  void loadListing(Fields raw, {List<RegionNode> tree = const []}) {
    final category = raw['category'] is Fields
        ? (raw['category'] as Fields)['slug']?.toString()
        : null;
    final resolved = _resolveListingLocation(raw, tree);
    final attributes = <String, Object?>{};
    final rawAttributes = raw['attributes'];
    if (rawAttributes is List) {
      for (final item in rawAttributes.whereType<Fields>()) {
        final key = item['key']?.toString();
        if (key == null || key.isEmpty) continue;
        final value = item['value'];
        if (value == null) continue;
        attributes[key] = value;
      }
    }
    final price = raw['price'];
    state = PublishWizardState(
      step: category == null || category.isEmpty
          ? PublishStep.category
          : PublishStep.details,
      category: category,
      title: raw['title']?.toString() ?? '',
      description: raw['description']?.toString() ?? '',
      priceType: raw['price_type']?.toString() ?? 'fixed',
      price: price == null ? '' : price.toString(),
      condition: raw['condition']?.toString(),
      attributes: attributes,
      regionId: resolved.regionId,
      districtId: resolved.districtId,
      township: resolved.township,
      address: raw['address']?.toString() ?? '',
      contactPhone: raw['contact_phone']?.toString() ?? '',
      errors: const {},
    );
    ref.read(publishProvider.notifier).clearFailure();
  }

  ({int? regionId, int? districtId, String? township}) _resolveListingLocation(
    Fields raw,
    List<RegionNode> tree,
  ) {
    final location = raw['location'] is Fields
        ? raw['location'] as Fields
        : const <String, dynamic>{};
    final region = location['region'] is Fields
        ? location['region'] as Fields
        : const <String, dynamic>{};
    final district = location['district'] is Fields
        ? location['district'] as Fields
        : const <String, dynamic>{};
    final township = location['township'] is Fields
        ? location['township'] as Fields
        : const <String, dynamic>{};
    int? regionId = _intOrNull(region['id']);
    int? districtId = _intOrNull(district['id']);
    String? slug = township['slug']?.toString() ?? location['slug']?.toString();
    if (slug != null && slug.trim().isEmpty) slug = null;
    final name = township['name']?.toString() ?? location['name']?.toString();

    if ((regionId == null || districtId == null || slug == null) &&
        tree.isNotEmpty) {
      for (final regionNode in tree) {
        for (final districtNode in regionNode.districts) {
          for (final townshipNode in districtNode.townships) {
            final matches =
                (slug != null && townshipNode.slug == slug) ||
                (name != null &&
                    (townshipNode.name == name || townshipNode.slug == name));
            if (!matches) continue;
            regionId ??= regionNode.id;
            districtId ??= districtNode.id;
            slug ??= townshipNode.slug;
          }
        }
      }
    }
    return (regionId: regionId, districtId: districtId, township: slug);
  }

  int? _intOrNull(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }

  /// Full PATCH body for an existing listing, including explicit nulls so
  /// cleared optional fields are removed on the server.
  Fields buildUpdateBody(Fields schema) {
    final body = <String, dynamic>{
      'category': state.category,
      'title': state.title.trim(),
      'description': state.description.trim(),
      'price_type': state.priceType,
      'condition': schema['has_condition'] == true ? state.condition : null,
      'township': state.township,
      'address': state.address.trim().isEmpty ? null : state.address.trim(),
      'contact_phone': state.contactPhone.trim().isEmpty
          ? null
          : normalizeMyanmarPhone(state.contactPhone) ??
                state.contactPhone.trim(),
    };
    if (state.priceType == 'contact_for_price') {
      body['price'] = null;
    } else {
      final price = state.price.trim();
      body['price'] = price.isEmpty ? null : (int.tryParse(price) ?? price);
    }
    final attributes = <String, dynamic>{};
    for (final attr in categoryAttributes(schema)) {
      final key = attr['key']?.toString();
      if (key == null || key.isEmpty) continue;
      final value = state.attributes[key];
      if (value == null) continue;
      final type = attr['type']?.toString();
      if (type == 'boolean') {
        if (value is bool) attributes[key] = value ? '1' : '0';
      } else if (type == 'multi_select') {
        if (value is List && value.isNotEmpty) {
          attributes[key] = value.map((item) => item.toString()).toList();
        }
      } else {
        final text = value.toString().trim();
        if (text.isNotEmpty) attributes[key] = text;
      }
    }
    body['attributes'] = attributes;
    return body;
  }

  Map<String, String> _validateDetails(Fields schema) {
    final errors = <String, String>{};
    final title = state.title.trim();
    if (title.length < 5) {
      errors['title'] = 'title_min';
    } else if (title.length > 120) {
      errors['title'] = 'title_max';
    }
    final description = state.description.trim();
    if (description.length < 20) {
      errors['description'] = 'description_min';
    } else if (description.length > 5000) {
      errors['description'] = 'description_max';
    }
    if (!_priceTypes.contains(state.priceType)) {
      errors['price_type'] = 'required';
    }
    final contactForPrice = state.priceType == 'contact_for_price';
    final priceRequired = schema['price_required'] != false;
    if (!contactForPrice) {
      final price = state.price.trim();
      if (price.isEmpty) {
        if (priceRequired) errors['price'] = 'price_required';
      } else if (!RegExp(r'^\d+$').hasMatch(price)) {
        errors['price'] = 'price_digits';
      } else if (int.parse(price) > 999999999999) {
        errors['price'] = 'price_max';
      }
    }
    if (schema['has_condition'] == true &&
        !_conditions.contains(state.condition)) {
      errors['condition'] = 'condition_required';
    }
    return errors;
  }

  Map<String, String> _validateFields(Fields schema) {
    final errors = <String, String>{};
    for (final attr in categoryAttributes(schema)) {
      final key = attr['key']?.toString();
      if (key == null || key.isEmpty) continue;
      final type = attr['type']?.toString() ?? 'text';
      final required = attr['is_required'] == true;
      final value = state.attributes[key];
      final options = (attr['options'] as List? ?? const [])
          .whereType<Fields>()
          .map((option) => option['value']?.toString() ?? '')
          .where((option) => option.isNotEmpty)
          .toSet();
      final error = switch (type) {
        'boolean' => required && value is! bool ? 'required' : null,
        'multi_select' =>
          value == null || value is! List || value.isEmpty
              ? (required ? 'select_one' : null)
              : value.any((item) => !options.contains(item.toString()))
              ? 'invalid'
              : null,
        'select' =>
          value == null || value.toString().trim().isEmpty
              ? (required ? 'required' : null)
              : options.isNotEmpty && !options.contains(value.toString())
              ? 'invalid'
              : null,
        'number' || 'decimal' => _validateNumber(value, required),
        'year' => _validateYear(value, required),
        _ => _validateText(value, required),
      };
      if (error != null) errors['attr.$key'] = error;
    }
    return errors;
  }

  String? _validateText(Object? value, bool required) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty) return required ? 'required' : null;
    if (text.length > 255) return 'too_long';
    return null;
  }

  String? _validateNumber(Object? value, bool required) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty) return required ? 'required' : null;
    final number = num.tryParse(text);
    if (number == null) return 'number';
    if (number < 0 || number > 9999999999999) return 'number';
    return null;
  }

  String? _validateYear(Object? value, bool required) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty) return required ? 'required' : null;
    final year = int.tryParse(text);
    if (year == null) return 'year';
    if (year < 1900 || year > DateTime.now().year + 1) return 'year';
    return null;
  }

  Map<String, String> _validateLocation() {
    final errors = <String, String>{};
    if (state.township == null || state.township!.isEmpty) {
      errors['township'] = 'required';
    }
    if (state.address.trim().length > 255) {
      errors['address'] = 'too_long';
    }
    final phone = state.contactPhone.trim();
    if (phone.isNotEmpty && normalizeMyanmarPhone(phone) == null) {
      errors['contact_phone'] = 'phone_invalid';
    }
    return errors;
  }

  Fields buildBody(Fields schema) {
    final body = <String, dynamic>{
      'category': ?state.category,
      'title': state.title.trim(),
      'description': state.description.trim(),
      'price_type': state.priceType,
    };
    if (state.priceType != 'contact_for_price') {
      final price = state.price.trim();
      if (price.isNotEmpty) body['price'] = price;
    }
    if (schema['has_condition'] == true && state.condition != null) {
      body['condition'] = state.condition;
    }
    if (state.township != null) body['township'] = state.township;
    final address = state.address.trim();
    if (address.isNotEmpty) body['address'] = address;
    final phone = state.contactPhone.trim();
    if (phone.isNotEmpty) {
      body['contact_phone'] = normalizeMyanmarPhone(phone) ?? phone;
    }
    final attributes = <String, dynamic>{};
    for (final attr in categoryAttributes(schema)) {
      final key = attr['key']?.toString();
      if (key == null || key.isEmpty) continue;
      final value = state.attributes[key];
      if (value == null) continue;
      final type = attr['type']?.toString();
      if (type == 'boolean') {
        if (value is bool) attributes[key] = value ? '1' : '0';
      } else if (type == 'multi_select') {
        if (value is List && value.isNotEmpty) {
          attributes[key] = value.map((item) => item.toString()).toList();
        }
      } else {
        final text = value.toString().trim();
        if (text.isNotEmpty) attributes[key] = text;
      }
    }
    if (attributes.isNotEmpty) body['attributes'] = attributes;
    return body;
  }
}
