import '../../shared/models/payload.dart';

enum FailureKind {
  offline,
  unauthorized,
  invalidResponse,
  server,
  validation,
  rateLimited,
  conflict,
  forbidden,
  notFound,
  maintenance,
  updateRequired,
}

class AppFailure implements Exception {
  const AppFailure(
    this.kind, {
    this.status,
    this.code,
    this.details,
    this.message,
    this.retryAfterSeconds,
  });

  final FailureKind kind;
  final int? status;
  final String? code;
  final Object? details;
  final String? message;
  final int? retryAfterSeconds;

  bool get isOffline => kind == FailureKind.offline;
  bool get isUnauthorized =>
      kind == FailureKind.unauthorized || status == 401;
  bool get isValidation => kind == FailureKind.validation || status == 422;

  int? get retryAfter =>
      retryAfterSeconds ?? _readInt(_detailsMap?['retry_after']);

  int? get attemptsRemaining =>
      _readInt(_detailsMap?['attempts_remaining']);

  Map<String, dynamic>? get _detailsMap =>
      details is Fields ? details as Fields : null;

  /// Server `VALIDATION_ERROR.details`: field path -> messages.
  Map<String, List<String>> get fieldErrors {
    final result = <String, List<String>>{};
    final map = _detailsMap;
    if (map == null) return result;
    for (final entry in map.entries) {
      final value = entry.value;
      if (value is List) {
        final messages = value
            .whereType<Object>()
            .map((item) => item.toString())
            .where((item) => item.isNotEmpty)
            .toList();
        if (messages.isNotEmpty) result[entry.key] = messages;
      } else if (value is String && value.isNotEmpty) {
        result[entry.key] = [value];
      }
    }
    return result;
  }

  String? get fieldMessage {
    final fields = fieldErrors;
    if (fields.isEmpty) return null;
    return fields.values.first.first;
  }

  static int? _readInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  @override
  String toString() =>
      'AppFailure($kind, status: $status, code: $code, message: $message)';
}
