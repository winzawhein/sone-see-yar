import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/push/firebase_push_messaging_service.dart';
import '../core/push/push_providers.dart';
import '../core/services/session.dart';
import '../firebase_options.dart';
import '../shared/providers/language.dart';
import '../shared/providers/theme.dart';
import 'app.dart';
import 'launch_splash.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  final startup = _prepareApp();
  runApp(
    FutureBuilder<ProviderContainer>(
      future: startup,
      builder: (context, snapshot) {
        if (snapshot.hasError) return ErrorWidget(snapshot.error!);
        final container = snapshot.data;
        if (container == null) return const LaunchSplash();
        return LaunchSplash(
          dark: container.read(themeModeProvider) == ThemeMode.dark,
          burmese: container.read(languageProvider) == 'my',
          child: UncontrolledProviderScope(
            container: container,
            child: const SoneSeeYarApp(),
          ),
        );
      },
    ),
  );
  await startup;
}

Future<ProviderContainer> _prepareApp() async {
  final firebaseReady = await _initializeFirebase();
  if (firebaseReady) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await _configureCrashlytics();
  }
  final container = ProviderContainer(
    overrides: [firebaseReadyProvider.overrideWithValue(firebaseReady)],
  );
  await Future.wait([
    AsyncValue.guard(container.read(sessionProvider.notifier).restore),
    AsyncValue.guard(container.read(languageProvider.notifier).restore),
    AsyncValue.guard(container.read(themeModeProvider.notifier).restore),
  ]);
  return container;
}

/// Firebase is configured for Android and iOS. Other platforms (including
/// host VM tests) fall back to the no-op push service instead of crashing.
Future<bool> _initializeFirebase() async {
  if (kIsWeb) return false;
  final supported =
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
  if (!supported) return false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    return true;
  } catch (error) {
    debugPrint('Firebase initialization failed; continuing without it: $error');
    return false;
  }
}

Future<void> _configureCrashlytics() async {
  try {
    final crashlytics = FirebaseCrashlytics.instance;
    await crashlytics.setCrashlyticsCollectionEnabled(!kDebugMode);
    if (kDebugMode) return;
    FlutterError.onError = (details) {
      unawaited(
        crashlytics.recordFlutterFatalError(details).catchError((Object _) {}),
      );
    };
    PlatformDispatcher.instance.onError = (error, stackTrace) {
      unawaited(
        crashlytics
            .recordError(error, stackTrace, fatal: true)
            .catchError((Object _) {}),
      );
      return true;
    };
  } catch (_) {
    /* Crash reporting is optional and must never block app startup. */
  }
}
