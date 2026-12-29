import '../../../../core/errors/app_failure.dart';
import '../../../../shared/models/payload.dart';

class TownshipNode {
  const TownshipNode({
    required this.id,
    required this.slug,
    required this.name,
  });
  final int id;
  final String slug;
  final String name;
}

class DistrictNode {
  const DistrictNode({
    required this.id,
    required this.slug,
    required this.name,
    required this.townships,
  });
  final int id;
  final String slug;
  final String name;
  final List<TownshipNode> townships;
}

class RegionNode {
  const RegionNode({
    required this.id,
    required this.slug,
    required this.name,
    required this.districts,
  });
  final int id;
  final String slug;
  final String name;
  final List<DistrictNode> districts;
}

List<RegionNode> parseRegionTree(Object? raw) {
  if (raw is! List) throw const AppFailure(FailureKind.invalidResponse);
  return [
    for (final item in raw)
      if (item is Fields)
        RegionNode(
          id: _int(item['id']),
          slug: _string(item['slug']),
          name: _string(item['name']),
          districts: _parseDistricts(item['districts']),
        )
      else
        throw const AppFailure(FailureKind.invalidResponse),
  ];
}

List<DistrictNode> _parseDistricts(Object? raw) {
  if (raw is! List) throw const AppFailure(FailureKind.invalidResponse);
  return [
    for (final item in raw)
      if (item is Fields)
        DistrictNode(
          id: _int(item['id']),
          slug: _string(item['slug']),
          name: _string(item['name']),
          townships: _parseTownships(item['townships']),
        )
      else
        throw const AppFailure(FailureKind.invalidResponse),
  ];
}

List<TownshipNode> _parseTownships(Object? raw) {
  if (raw is! List) throw const AppFailure(FailureKind.invalidResponse);
  return [
    for (final item in raw)
      if (item is Fields)
        TownshipNode(
          id: _int(item['id']),
          slug: _string(item['slug']),
          name: _string(item['name']),
        )
      else
        throw const AppFailure(FailureKind.invalidResponse),
  ];
}

int _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw const AppFailure(FailureKind.invalidResponse);
}

String _string(Object? value) {
  if (value is String && value.isNotEmpty) return value;
  throw const AppFailure(FailureKind.invalidResponse);
}
