import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'noop_push_messaging_service.dart';
import 'push_messaging_service.dart';
import 'url_launcher_service.dart';

final pushMessagingServiceProvider = Provider<PushMessagingService>(
  (ref) => const NoopPushMessagingService(),
);

final urlLauncherServiceProvider = Provider<UrlLauncherService>(
  (ref) => const UrlLauncherServiceImpl(),
);
