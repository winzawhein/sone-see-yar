import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/system_providers.dart';

final systemOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(systemRepositoryProvider).configuration();
  return result.summaries(['name'], ['latest_app_version'], section: 'app');
}, retry: (_, _) => null);
