import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/pages_providers.dart';

final pagesOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(pagesRepositoryProvider).details('privacy');
  return result.summaries(['title'], ['content']);
}, retry: (_, _) => null);
