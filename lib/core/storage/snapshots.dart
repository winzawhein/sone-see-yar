import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/environment.dart';
import '../errors/app_failure.dart';
import '../services/session.dart';

import 'package:sone_see_yar/shared/providers/language.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

final onlineProvider = StreamProvider<bool>((ref) async* {
  try {
    final network = Connectivity();
    yield !(await network.checkConnectivity()).contains(
      ConnectivityResult.none,
    );
    yield* network.onConnectivityChanged
        .map((x) => !x.contains(ConnectivityResult.none))
        .distinct();
  } catch (_) {
    yield true;
  }
});
String digest(String input) => sha256.convert(utf8.encode(input)).toString();
final snapshotsProvider = Provider((_) => Snapshots());

class Snapshots {
  static const secure = FlutterSecureStorage();
  late final prefs = SharedPreferencesAsync();
  String key(String scope, String? token) =>
      'ssy.v1.${digest('${Environment.baseUrl}|$scope|$token')}';
  Future<String?> read(String key, bool private) =>
      private ? secure.read(key: key) : prefs.getString(key);
  Future<void> write(String key, bool private, String data) async {
    if (data.length > 240000) return;
    if (private) {
      await secure.write(key: key, value: data);
    } else {
      await prefs.setString(key, data);
    }
  }
}

typedef Snapshot<T> = ({T value, bool saved, bool refreshing});
void retain(Ref ref) {
  final link = ref.keepAlive();
  Timer? timer;
  ref.onCancel(() {
    timer?.cancel();
    timer = Timer(const Duration(minutes: 3), link.close);
  });
  ref.onResume(() => timer?.cancel());
  ref.onDispose(() => timer?.cancel());
}

Stream<Snapshot<T>> cached<T>(
  Ref ref,
  String scope,
  Future<T> Function() fetch,
  T Function(Object?) decode,
  Object? Function(T) encode, {
  bool private = false,
  String variant = '',
}) {
  retain(ref);
  final online = ref.watch(onlineProvider.select((a) => a.value ?? true));
  final store = ref.watch(snapshotsProvider);
  final token = private ? ref.watch(sessionTokenProvider) : null;
  final key = store.key('$scope.${ref.watch(languageProvider)}', token);
  final tag = digest(variant);
  Stream<Snapshot<T>> load() async* {
    if (private && token == null) {
      throw const AppFailure(FailureKind.unauthorized);
    }
    T? old;
    String? previous;
    try {
      final raw = await store.read(key, private);
      if (raw != null) {
        final map = jsonDecode(raw) as Fields;
        if (map['tag'] == tag) {
          old = decode(map['value']);
          previous = raw;
        }
      }
    } catch (_) {
      /* corrupt or unavailable storage is a cache miss */
    }
    if (!ref.mounted) return;
    if (old != null) yield (value: old, saved: true, refreshing: online);
    if (!online) {
      if (old == null) throw const AppFailure(FailureKind.offline);
      return;
    }
    try {
      final value = await fetch();
      if (!ref.mounted) return;
      yield (value: value, saved: false, refreshing: false);
      try {
        final raw = jsonEncode({'tag': tag, 'value': encode(value)});
        if (raw != previous) {
          await store.write(key, private, raw);
        }
      } catch (_) {
        /* Keep live data usable. */
      }
    } catch (e) {
      if (!ref.mounted) return;
      if (old == null ||
          e is AppFailure && e.status != null && e.status! < 500) {
        rethrow;
      }
      yield (value: old, saved: true, refreshing: false);
    }
  }

  return load();
}
