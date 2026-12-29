import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../../../pages/domain/entities/static_page.dart';
import '../providers/system_providers.dart';

final authenticationConfigProvider = Provider<AuthenticationConfig>(
  (ref) =>
      ref.watch(appConfigProvider).value?.authentication ??
      const AuthenticationConfig(),
);

final systemOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(systemRepositoryProvider).configuration();
  return result.summaries(['name'], ['latest_app_version'], section: 'app');
}, retry: (_, _) => null);

final appConfigProvider = FutureProvider<AppConfig>((ref) async {
  final result = await ref.watch(systemRepositoryProvider).configuration();
  return AppConfig.fromJson(result.data);
}, retry: (_, _) => null);

final billingEnabledProvider = Provider<bool>(
  (ref) => ref.watch(appConfigProvider).value?.features.billingEnabled ?? false,
);

final chatEnabledProvider = Provider<bool>(
  (ref) => ref.watch(appConfigProvider).value?.features.chatEnabled ?? true,
);
