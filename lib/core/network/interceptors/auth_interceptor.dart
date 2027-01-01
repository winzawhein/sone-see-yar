import 'package:dio/dio.dart';

import '../../../shared/models/payload.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(
    this.token,
    this.expire, {
    this.onExpire,
    this.currentLocation,
  });

  final String? Function() token;
  final Future<void> Function() expire;
  final Future<void> Function({String? next, String? reason, String? message})?
  onExpire;
  final String? Function()? currentLocation;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final value = token();
    if (options.extra['private'] == true) {
      if (value == null ||
          options.uri.scheme != 'https' ||
          options.uri.origin != Uri.parse(options.baseUrl).origin) {
        return handler.reject(
          DioException(
            requestOptions: options,
            response: Response(requestOptions: options, statusCode: 401),
          ),
        );
      }
      options.headers['Authorization'] = 'Bearer $value';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final current = token();
    final request = err.requestOptions;
    final matches =
        current != null &&
        request.extra['private'] == true &&
        request.headers['Authorization'] == 'Bearer $current';
    if (matches) {
      final status = err.response?.statusCode;
      final data = err.response?.data;
      final error = data is Fields ? data['error'] : null;
      final code = error is Fields ? error['code']?.toString() : null;
      // A rejected Firebase credential does not invalidate the app session.
      final invalidGoogleToken =
          request.path == 'me/google' && code == 'GOOGLE_TOKEN_INVALID';
      if (status == 401 && !invalidGoogleToken) {
        await _expire(reason: 'session_expired', next: _privateNextLocation());
      } else if (status == 403 && code == 'ACCOUNT_SUSPENDED') {
        final message = data is Fields && data['message'] is String
            ? data['message'] as String
            : null;
        await _expire(reason: 'suspended', message: message);
      }
    }
    handler.next(err);
  }

  Future<void> _expire({String? reason, String? next, String? message}) async {
    try {
      if (onExpire != null) {
        await onExpire!(reason: reason, next: next, message: message);
      } else {
        await expire();
      }
    } catch (_) {
      /* Session is already cleared in memory. */
    }
  }

  String? _privateNextLocation() {
    final location = currentLocation?.call();
    if (location == null || location.isEmpty) return null;
    final uri = Uri.tryParse(location);
    if (uri == null) return null;
    final path = uri.path;
    if (path == '/' ||
        path == '/home' ||
        path == '/login' ||
        path == '/register' ||
        path == '/forgot-password') {
      return null;
    }
    return location.startsWith('/') ? location : null;
  }
}
