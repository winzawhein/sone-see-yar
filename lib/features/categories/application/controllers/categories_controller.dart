import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/categories_providers.dart';

final categoriesOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(categoriesRepositoryProvider).all();
  return result.summaries(['name'], ['price_label']);
}, retry: (_, _) => null);
