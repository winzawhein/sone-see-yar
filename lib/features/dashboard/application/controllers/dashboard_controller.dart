import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/dashboard_providers.dart';

final dashboardOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(dashboardRepositoryProvider).overview();
  return result.metrics();
}, retry: (_, _) => null);
