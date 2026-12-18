enum FailureKind { offline, unauthorized, invalidResponse, server, validation }

class AppFailure implements Exception {
  const AppFailure(this.kind, {this.status, this.code, this.details});
  final FailureKind kind;
  final int? status;
  final String? code;
  final Object? details;
  @override
  String toString() => 'AppFailure($kind, $status)';
}
