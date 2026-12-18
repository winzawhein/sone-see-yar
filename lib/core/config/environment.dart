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
  static String get platform => kIsWeb ? 'web' : defaultTargetPlatform.name;
}
