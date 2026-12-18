import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/shop_providers.dart';

final shopOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(shopRepositoryProvider).mine();
  return result.summaries(['name'], ['description']);
}, retry: (_, _) => null);
