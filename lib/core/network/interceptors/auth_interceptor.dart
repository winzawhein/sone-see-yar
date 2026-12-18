import 'package:dio/dio.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this.token, this.expire);
  final String? Function() token;
  final Future<void> Function() expire;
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
    if (err.response?.statusCode == 401 &&
        token() != null &&
        err.requestOptions.headers['Authorization'] == 'Bearer ${token()}') {
      try {
        await expire();
      } catch (_) {
        /* Session is already cleared in memory. */
      }
    }
    handler.next(err);
  }
}
