import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/profile_providers.dart';

final profileOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(profileRepositoryProvider).me();
  return result.summaries(['name', 'user.name'], ['phone', 'user.phone']);
}, retry: (_, _) => null);
