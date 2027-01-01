import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/system/application/controllers/maintenance_controller.dart';
import '../../shared/models/payload.dart';
import '../errors/app_failure.dart';
import 'api_client.dart';
import 'api_endpoints.dart';

final remoteSourceProvider = Provider(
  (ref) => RemoteSource(
    ref.watch(apiClientProvider),
    onMaintenance: (message, endsAt) => ref
        .read(maintenanceProvider.notifier)
        .show(message: message, endsAt: endsAt),
  ),
);

class RemoteSource {
  const RemoteSource(this._client, {this.onMaintenance});
  final Dio _client;
  final void Function(String? message, DateTime? endsAt)? onMaintenance;
  Future<Payload> send(
    ApiEndpoint endpoint, {
    List<String> segments = const [],
    Fields query = const {},
    Fields body = const {},
    Map<String, Upload> files = const {},
    String? key,
    Map<String, StreamUpload> streams = const {},
    void Function(int, int)? progress,
  }) async {
    var index = 0;
    final path = endpoint.path.replaceAllMapped(RegExp(r'\{[^}]+\}'), (_) {
      final id = segments[index++];
      if (id.isEmpty || id == '.' || id == '..') {
        throw const AppFailure(FailureKind.validation);
      }
      return Uri.encodeComponent(id);
    });
    final form = files.isEmpty && streams.isEmpty
        ? null
        : FormData.fromMap(body, ListFormat.multiCompatible);
    streams.forEach(
      (field, file) => form!.files.add(
        MapEntry(
          field,
          MultipartFile.fromStream(file.open, file.length, filename: file.name),
        ),
      ),
    );
    files.forEach(
      (field, file) => form!.files.add(
        MapEntry(
          field,
          MultipartFile.fromBytes(file.bytes, filename: file.name),
        ),
      ),
    );
    try {
      final response = await _client.request<Object?>(
        path,
        queryParameters: query,
        onSendProgress: progress,
        data: form ?? (body.isEmpty ? null : body),
        options: Options(
          method: endpoint.method,
          extra: {'private': endpoint.private},
          headers: {
            'Accept': 'application/json',
            if (form == null) 'Content-Type': 'application/json',
            'Idempotency-Key': ?key,
          },
        ),
      );
      final raw = response.data;
      if (response.statusCode == 204) return const Payload(null);
      if (endpoint == ApiEndpoint.chatAuthorize &&
          raw is Fields &&
          raw.containsKey('auth')) {
        return Payload(raw);
      }
      if (raw is Fields && raw['success'] == true) {
        return Payload(
          endpoint == ApiEndpoint.unifiedSearch
              ? <String, dynamic>{
                  ...(raw['data'] as Fields),
                  'featured': raw['featured'] ?? const [],
                  'meta': raw['meta'] ?? const {},
                  'links': raw['links'] ?? const {},
                }
              : raw['data'],
          meta: raw['meta'] as Fields? ?? const {},
          message: raw['message'] as String?,
        );
      }
      if (raw is Fields && raw['success'] == false) {
        throw _failure(raw, response.statusCode, response.headers);
      }
      throw const AppFailure(FailureKind.invalidResponse);
    } on DioException catch (e) {
      if (e.response == null) throw const AppFailure(FailureKind.offline);
      throw _failure(
        e.response?.data,
        e.response?.statusCode,
        e.response?.headers,
      );
    } on TypeError {
      throw const AppFailure(FailureKind.invalidResponse);
    }
  }

  AppFailure _failure(Object? raw, int? status, Headers? headers) {
    final map = raw is Fields ? raw : null;
    final error = map?['error'];
    final errorMap = error is Fields ? error : null;
    final rawDetails = errorMap?['details'];
    final details = rawDetails is Fields
        ? rawDetails
        : const <String, dynamic>{};
    final message = map?['message'];
    final headerRetry = headers?.value('retry-after');
    final retryAfter =
        int.tryParse(headerRetry ?? '') ?? _asInt(details['retry_after']);
    final failure = AppFailure(
      switch (status) {
        401 => FailureKind.unauthorized,
        403 => FailureKind.forbidden,
        404 => FailureKind.notFound,
        409 => FailureKind.conflict,
        422 => FailureKind.validation,
        426 => FailureKind.updateRequired,
        429 => FailureKind.rateLimited,
        503 => FailureKind.maintenance,
        _ => FailureKind.server,
      },
      status: status,
      code: errorMap?['code']?.toString(),
      details: details,
      message: message is String && message.isNotEmpty ? message : null,
      retryAfterSeconds: retryAfter,
    );
    if (failure.kind == FailureKind.maintenance &&
        failure.code != 'CHAT_DISABLED') {
      final rawEndsAt = details['ends_at'];
      final endsAt = rawEndsAt is String && rawEndsAt.trim().isNotEmpty
          ? DateTime.tryParse(rawEndsAt.trim())
          : null;
      onMaintenance?.call(failure.message, endsAt);
    }
    return failure;
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
