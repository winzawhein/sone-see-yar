import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/session.dart';
import '../config/environment.dart';
import '../../shared/providers/language.dart';
import 'interceptors/auth_interceptor.dart';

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
        'Accept-Language': ref.watch(languageProvider),
        'X-App-Version': Environment.version,
        'X-App-Platform': Environment.platform,
      },
    ),
  );
  dio.interceptors.add(
    AuthInterceptor(
      () => ref.read(sessionProvider),
      () => ref.read(sessionProvider.notifier).clear(),
    ),
  );
  ref.onDispose(() => dio.close(force: true));
  return dio;
});
