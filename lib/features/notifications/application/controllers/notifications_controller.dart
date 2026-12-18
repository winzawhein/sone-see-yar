import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/notifications_providers.dart';

final notificationsOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(notificationsRepositoryProvider).mine();
  return result.summaries(['title', 'data.title'], ['body', 'data.body']);
}, retry: (_, _) => null);
