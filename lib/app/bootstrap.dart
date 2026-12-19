import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/session.dart';
import '../shared/providers/language.dart';
import '../shared/providers/theme.dart';
import 'app.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  await Future.wait([
    AsyncValue.guard(container.read(sessionProvider.notifier).restore),
    AsyncValue.guard(container.read(languageProvider.notifier).restore),
    AsyncValue.guard(container.read(themeModeProvider.notifier).restore),
  ]);
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const SoneSeeYarApp(),
    ),
  );
}
