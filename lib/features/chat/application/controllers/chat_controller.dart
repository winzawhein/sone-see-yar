import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';

import '../providers/chat_providers.dart';

final chatOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(chatRepositoryProvider).conversations();
  return result.summaries(
    ['other_user.name', 'listing.title'],
    ['last_message.body', 'listing.title'],
  );
}, retry: (_, _) => null);
