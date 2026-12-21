import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/environment.dart';
import '../services/route_location.dart';
import '../services/session.dart';
import '../../shared/providers/language.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/logging_interceptor.dart';

final apiClientProvider = Provider((ref) {
  const timeout = Duration(seconds: 15);
  const url = Environment.baseUrl;
  final dio = Dio(
    BaseOptions(
      baseUrl: url.endsWith('/') ? url : '$url/',
      connectTimeout: timeout,
      receiveTimeout: timeout,
      followRedirects: false,
      headers: {
        'Accept': 'application/json',
        'X-App-Version': Environment.version,
        'X-App-Platform': Environment.apiPlatform,
      },
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        options.headers['Accept-Language'] = apiLanguage(
          ref.read(languageProvider),
        );
        handler.next(options);
      },
    ),
  );
  dio.interceptors.add(
    AuthInterceptor(
      () => ref.read(sessionProvider).token,
      () => ref.read(sessionProvider.notifier).expire(),
      onExpire: ({next, reason, message}) => ref
          .read(sessionProvider.notifier)
          .expire(reason: reason, next: next, message: message),
      currentLocation: () => ref.read(routeLocationProvider).value,
    ),
  );
  if (kDebugMode) {
    dio.interceptors.add(LoggingInterceptor());
  }
  ref.onDispose(() => dio.close(force: true));
  return dio;
});
