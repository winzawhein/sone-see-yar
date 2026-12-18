import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/payload.dart';
import '../errors/app_failure.dart';
import 'api_client.dart';
import 'api_endpoints.dart';

final remoteSourceProvider = Provider(
  (ref) => RemoteSource(ref.watch(apiClientProvider)),
);

class RemoteSource {
  const RemoteSource(this._client);
  final Dio _client;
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
          headers: {'Idempotency-Key': ?key},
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
          raw['data'],
          meta: raw['meta'] as Fields? ?? const {},
          message: raw['message'] as String?,
        );
      }
      if (raw is Fields && raw['success'] == false) {
        throw _failure(raw, response.statusCode);
      }
      throw const AppFailure(FailureKind.invalidResponse);
    } on DioException catch (e) {
      if (e.response == null) throw const AppFailure(FailureKind.offline);
      throw _failure(e.response?.data, e.response?.statusCode);
    } on TypeError {
      throw const AppFailure(FailureKind.invalidResponse);
    }
  }

  AppFailure _failure(Object? raw, int? status) {
    final error = raw is Fields ? raw['error'] : null;
    return AppFailure(
      switch (status) {
        401 => FailureKind.unauthorized,
        422 => FailureKind.validation,
        _ => FailureKind.server,
      },
      status: status,
      code: error is Fields ? error['code']?.toString() : null,
      details: error is Fields ? error['details'] : null,
    );
  }
}
