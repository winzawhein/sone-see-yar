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

  /// OAuth client IDs used by native Google Sign-In. Leave empty to fall back
  /// to the platform Firebase configuration files.
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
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
