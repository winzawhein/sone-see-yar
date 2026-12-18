import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/locations_providers.dart';

final locationsOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(locationsRepositoryProvider).regions();
  return result.summaries(['name'], ['type_label']);
}, retry: (_, _) => null);
