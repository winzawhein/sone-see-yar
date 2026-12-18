import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/settings_providers.dart';

final settingsOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(settingsRepositoryProvider).preferences();
  return result.metrics();
}, retry: (_, _) => null);
