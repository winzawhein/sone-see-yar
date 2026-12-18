import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/devices_providers.dart';

final devicesOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(devicesRepositoryProvider).mine();
  return result.summaries(
    ['device_name', 'name', 'platform'],
    ['last_used_at', 'last_seen_at'],
  );
}, retry: (_, _) => null);
