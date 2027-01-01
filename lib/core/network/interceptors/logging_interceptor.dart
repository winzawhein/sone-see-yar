import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Logs endpoint, request and response details to the console.
///
/// Wired into the Dio client only in debug builds so release logs stay clean.
class LoggingInterceptor extends Interceptor {
  LoggingInterceptor({
    this.maxBodyLength = 3000,
    void Function(String message)? log,
  }) : _log = log ?? ((message) => debugPrint(message));

  /// Bodies longer than this are truncated to keep the console readable.
  final int maxBodyLength;

  final void Function(String message) _log;

  static const _sensitiveHeaders = {'authorization', 'cookie', 'set-cookie'};

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final lines = <String>['--> ${options.method} ${options.uri}'];
    final headers = _formatHeaders(options.headers);
    if (headers.isNotEmpty) lines.add('headers: $headers');
    final body = _formatBody(options.data);
    if (body != null) lines.add('body: $body');
    _log(lines.join('\n'));
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final options = response.requestOptions;
    final lines = <String>[
      '<-- ${response.statusCode} ${options.method} ${options.uri}',
    ];
    final body = _formatBody(response.data);
    if (body != null) lines.add('body: $body');
    _log(lines.join('\n'));
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final options = err.requestOptions;
    final response = err.response;
    final lines = <String>[
      '<-- ${response?.statusCode ?? err.type.name} '
          '${options.method} ${options.uri}',
      'error: ${err.type.name}${err.message == null ? '' : ' (${err.message})'}',
    ];
    final body = _formatBody(response?.data);
    if (body != null) lines.add('body: $body');
    _log(lines.join('\n'));
    handler.next(err);
  }

  String _formatHeaders(Map<String, dynamic> headers) => headers.entries
      .map(
        (entry) =>
            '${entry.key}: '
            '${_sensitiveHeaders.contains(entry.key.toLowerCase()) ? '***' : entry.value}',
      )
      .join(', ');

  Object? _redact(Object? value) => switch (value) {
    Map() => {
      for (final entry in value.entries)
        entry.key:
            RegExp(
              r'(^|_)(token|password|code|otp|password_confirmation)$',
              caseSensitive: false,
            ).hasMatch(entry.key.toString())
            ? '***'
            : _redact(entry.value),
    },
    List() => value.map(_redact).toList(),
    _ => value,
  };
  String? _formatBody(Object? data) {
    if (data == null) return null;
    if (data is FormData) {
      final fields = {for (final field in data.fields) field.key: field.value};
      final files = [
        for (final file in data.files)
          '${file.key}: ${file.value.filename ?? 'file'}',
      ];
      return _truncate(
        [
          if (fields.isNotEmpty) 'fields: ${_redact(fields)}',
          if (files.isNotEmpty) 'files: [$files]',
        ].join(' '),
      );
    }
    final text = switch (data) {
      String() => data,
      List<int>() => '<${data.length} bytes>',
      Stream() => '<stream>',
      _ => _encode(_redact(data)!),
    };
    return _truncate(text);
  }

  String _encode(Object data) {
    try {
      return const JsonEncoder.withIndent('  ').convert(data);
    } catch (_) {
      return data.toString();
    }
  }

  String _truncate(String value) {
    if (value.length <= maxBodyLength) return value;
    final remaining = value.length - maxBodyLength;
    return '${value.substring(0, maxBodyLength)}… $remaining chars truncated';
  }
}
