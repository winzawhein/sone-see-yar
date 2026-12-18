import '../../shared/models/payload.dart';
import '../../shared/models/summary.dart';

extension PayloadSummary on Payload {
  List<Summary> summaries(
    List<String> titles,
    List<String> subtitles, {
    String? section,
  }) {
    final raw = section == null ? data : object[section];
    final items = raw is List ? raw : [raw];
    String? first(Fields map, List<String> keys) {
      for (final key in keys) {
        Object? value = map;
        for (final part in key.split('.')) {
          value = value is Fields ? value[part] : null;
        }
        if (value is num || value is String && value.isNotEmpty) {
          return value.toString();
        }
      }
      return null;
    }

    return [
      for (final item in items.whereType<Fields>())
        if (first(item, titles) case final String title)
          (title: title, subtitle: first(item, subtitles)),
    ];
  }

  List<Summary> metrics() {
    final items = <Summary>[];
    void visit(Fields map, String prefix) {
      map.forEach((key, value) {
        final title = prefix + key.replaceAll('_', ' ');
        if (value is Fields) {
          visit(value, '$title · ');
        }
        if (value is num || value is bool) {
          items.add((title: title, subtitle: value.toString()));
        }
      });
    }

    if (data is Fields) visit(object, '');
    return items;
  }
}
