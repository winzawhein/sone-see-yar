import 'dart:async';
import 'dart:collection';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/core/network/api_client.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';
import 'package:sone_see_yar/core/services/session.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/shared/providers/language.dart';

import 'mobile_features_test.dart' show CacheFake;
import 'session_test.dart' show MemoryStore;

class _TestLanguage extends Language {
  @override
  Future<void> setLocale(String locale) async {
    state = locale == 'my' ? 'my' : 'en';
  }
}

final _fetchesProvider = Provider<Queue<Completer<String>>>(
  (ref) => Queue<Completer<String>>(),
);

final _cachedProbeProvider = StreamProvider.autoDispose<Snapshot<String>>((
  ref,
) {
  final fetches = ref.watch(_fetchesProvider);
  return cached<String>(
    ref,
    'probe',
    () => fetches.removeFirst().future,
    (raw) => raw! as String,
    (value) => value,
  );
}, retry: (_, _) => null);

void main() {
  test(
    'language change keeps the API client and updates Accept-Language',
    () async {
      final container = ProviderContainer(
        overrides: [
          tokenStoreProvider.overrideWithValue(MemoryStore()),
          languageProvider.overrideWith(_TestLanguage.new),
        ],
      );
      addTearDown(container.dispose);
      final first = container.read(apiClientProvider);
      final languages = <Object?>[];
      first.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            languages.add(options.headers['Accept-Language']);
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'success': true, 'data': []},
              ),
            );
          },
        ),
      );
      await RemoteSource(first).send(ApiEndpoint.categoriesAll);
      await container.read(languageProvider.notifier).setLocale('my');
      final second = container.read(apiClientProvider);
      expect(identical(first, second), isTrue);
      await RemoteSource(second).send(ApiEndpoint.categoriesAll);
      expect(languages, ['en', 'my']);
    },
  );

  test(
    'late cached fetch errors are ignored after a language rebuild',
    () async {
      final uncaught = <Object>[];
      await runZonedGuarded(() async {
        final first = Completer<String>();
        final second = Completer<String>();
        final fetches = Queue<Completer<String>>()..addAll([first, second]);
        final container = ProviderContainer(
          overrides: [
            snapshotsProvider.overrideWithValue(CacheFake()),
            onlineProvider.overrideWith((ref) => Stream.value(true)),
            languageProvider.overrideWith(_TestLanguage.new),
            _fetchesProvider.overrideWithValue(fetches),
          ],
        );
        try {
          AsyncValue<Snapshot<String>> latest =
              const AsyncLoading<Snapshot<String>>();
          final subscription = container.listen(
            _cachedProbeProvider,
            (_, next) => latest = next,
          );
          for (var i = 0; i < 5 && fetches.length == 2; i++) {
            await Future<void>.delayed(Duration.zero);
          }
          expect(fetches.length, 1);
          await container.read(languageProvider.notifier).setLocale('my');
          for (var i = 0; i < 5 && fetches.isNotEmpty; i++) {
            await Future<void>.delayed(Duration.zero);
          }
          expect(fetches, isEmpty);
          first.completeError(const AppFailure(FailureKind.offline));
          second.complete('my');
          for (var i = 0; i < 10 && latest.value?.value != 'my'; i++) {
            await Future<void>.delayed(Duration.zero);
          }
          expect(latest.value?.value, 'my');
          subscription.close();
        } finally {
          container.dispose();
        }
      }, (error, stack) => uncaught.add(error));
      expect(uncaught, isEmpty);
    },
  );
}
