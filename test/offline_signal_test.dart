import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/features/chat/application/controllers/chat_controller.dart';
import 'package:sone_see_yar/features/chat/presentation/pages/chat_page.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_states.dart';
import 'package:sone_see_yar/shared/widgets/offline_signal.dart';

void main() {
  testWidgets('offline inbox shows the full card and retry restores messages', (
    tester,
  ) async {
    var requests = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          inboxProvider.overrideWith((ref) async* {
            if (++requests == 1) throw const AppFailure(FailureKind.offline);
            yield (
              value: (items: <Map<String, dynamic>>[], pages: 1),
              saved: false,
              refreshing: false,
            );
          }),
        ],
        child: const MaterialApp(home: ChatPage(title: 'Messages')),
      ),
    );
    await tester.pumpAndSettle();
    final bar = tester.widget<AppBar>(find.byType(AppBar));
    expect(bar.automaticallyImplyLeading, isFalse);
    expect(bar.leading, isNull);
    expect(find.byIcon(Icons.refresh), findsOneWidget);
    expect(find.byType(GlassErrorState), findsOneWidget);
    expect(
      tester.widget<OfflineSignal>(find.byType(OfflineSignal)).compact,
      isFalse,
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(requests, 2);
    expect(find.byType(GlassErrorState), findsNothing);
    expect(find.textContaining('No conversations yet'), findsOneWidget);
  });

  testWidgets('network notice leaves content usable and clears on reconnect', (
    tester,
  ) async {
    final changes = StreamController<bool>();
    addTearDown(changes.close);
    var taps = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [onlineProvider.overrideWith((_) => changes.stream)],
        child: MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => taps++,
                    child: const Text('Cached'),
                  ),
                ),
                const OfflineNotice(),
              ],
            ),
          ),
        ),
      ),
    );
    changes.add(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('No internet connection'), findsOneWidget);
    expect(find.text('Cached'), findsOneWidget);
    await tester.tapAt(const Offset(400, 24));
    expect(taps, 1);
    changes.add(true);
    await tester.pumpAndSettle();
    expect(find.byType(OfflineSignal), findsNothing);
    changes.add(false);
    await tester.pumpAndSettle();
    expect(find.text('No internet connection'), findsNothing);
  });

  testWidgets(
    'offline artwork respects reduced motion and excludes server failures',
    (tester) async {
      for (final kind in [FailureKind.offline, FailureKind.server]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: GlassErrorState(
                  error: AppFailure(kind),
                  message: 'Load failed',
                  onRetry: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byType(OfflineSignal),
          kind == FailureKind.offline ? findsOneWidget : findsNothing,
        );
        expect(tester.binding.transientCallbackCount, 0);
      }
    },
  );
}
