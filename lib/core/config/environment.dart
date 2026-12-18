import 'package:flutter/foundation.dart';

abstract final class Environment {
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://www.soneseeyar.com/api/v1/',
  );
  static const version = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.0.0',
  );

  /// Backend accepts only lowercase `android`, `ios` or `web`.
  static String get apiPlatform {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      _ => 'web',
    };
  }

  /// Kept for existing callers; always lowercase.
  static String get platform => apiPlatform;
}
