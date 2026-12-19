import 'dart:developer' as developer;

import '../../features/auth/domain/entities/current_user.dart';
import '../../shared/models/payload.dart';
import '../errors/app_failure.dart';

const invalidResponse = AppFailure(FailureKind.invalidResponse);

Fields asMap(Object? raw, String label) {
  if (raw is Fields) return raw;
  developer.log('Invalid $label shape', name: 'profile');
  throw invalidResponse;
}

String asString(Fields map, String key, {String? label}) {
  final value = map[key];
  if (value is String && value.isNotEmpty) return value;
  developer.log('Invalid/missing string $key', name: label ?? 'dto');
  throw invalidResponse;
}

String? asOptionalString(Fields map, String key) {
  final value = map[key];
  if (value == null) return null;
  if (value is String) return value;
  throw invalidResponse;
}

bool asBool(Fields map, String key, {bool fallback = false}) {
  final value = map[key];
  if (value is bool) return value;
  if (!map.containsKey(key) || value == null) return fallback;
  throw invalidResponse;
}

int asInt(Fields map, String key) {
  final value = map[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    final parsed = int.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw invalidResponse;
}

int? asOptionalInt(Fields map, String key) {
  final value = map[key];
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  throw invalidResponse;
}

double? asOptionalNum(Fields map, String key) {
  final value = map[key];
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  throw invalidResponse;
}

DateTime? asOptionalDate(Fields map, String key) {
  final value = map[key];
  if (value == null) return null;
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw invalidResponse;
}

DateTime asDate(Fields map, String key) =>
    asOptionalDate(map, key) ?? (throw invalidResponse);

List<String> asStringList(Fields map, String key) {
  final value = map[key];
  if (value == null) return const [];
  if (value is List) {
    return [
      for (final item in value)
        if (item is String)
          item
        else
          throw invalidResponse,
    ];
  }
  throw invalidResponse;
}

ImageUrls? asOptionalImageUrls(Fields map, String key) {
  final value = map[key];
  if (value == null) return null;
  final image = asMap(value, key);
  return ImageUrls(
    thumb: asOptionalString(image, 'thumb'),
    medium: asOptionalString(image, 'medium'),
    large: asOptionalString(image, 'large'),
  );
}

List<Fields> asMapList(Object? raw, String label) {
  if (raw == null) return const [];
  if (raw is! List) throw invalidResponse;
  return [
    for (final item in raw)
      if (item is Fields) item else throw invalidResponse,
  ];
}

String? firstString(Fields map, List<String> keys) {
  for (final key in keys) {
    final value = map[key];
    if (value is String && value.isNotEmpty) return value;
  }
  return null;
}

Map<String, String?>? asOptionalStringMap(Object? raw) {
  if (raw == null) return null;
  if (raw is! Map) throw invalidResponse;
  return {
    for (final entry in raw.entries)
      if (entry.key is String)
        entry.key as String:
            entry.value == null || entry.value is String
            ? entry.value as String?
            : throw invalidResponse,
  };
}
