import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/environment.dart';

class TokenStore {
  const TokenStore();
  static const _storage = FlutterSecureStorage();
  static const _key = 'session.${Environment.baseUrl}';
  Future<String?> read() => _storage.read(key: _key);
  Future<void> save(String? value) => value == null
      ? _storage.delete(key: _key)
      : _storage.write(key: _key, value: value);
}
