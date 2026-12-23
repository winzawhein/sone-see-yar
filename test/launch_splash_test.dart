import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/app/launch_splash.dart';

void main() {
  testWidgets('launch waits for readiness, then reveals the same app once', (
    tester,
  ) async {
    await tester.pumpWidget(const LaunchSplash());
    await tester.pump(const Duration(seconds: 3));
    expect(find.byType(AbsorbPointer), findsOneWidget);
    const ready = LaunchSplash(dark: true, burmese: true, child: Text('Home'));
    await tester.pumpWidget(ready);
    expect(find.text('ဆုံဆည်းရာ'), findsOneWidget);
    final home = tester.element(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('ဆုံဆည်းရာ'), findsNothing);
    expect(tester.element(find.text('Home')), same(home));
    await tester.pumpWidget(const LaunchSplash(child: Text('Home')));
    expect(find.byType(AbsorbPointer), findsNothing);
  });

  testWidgets('launch blocks taps only while revealing the first screen', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      LaunchSplash(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => taps++,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 830));
    expect(find.text('Sone See Yar'), findsOneWidget);
    await tester.tapAt(const Offset(120, 120));
    expect(taps, 0);
    await tester.pump(const Duration(seconds: 1));
    await tester.tapAt(const Offset(120, 120));
    expect(taps, 1);
    expect(find.text('Sone See Yar'), findsNothing);
  });

  testWidgets('reduced motion skips the reveal on the first ready frame', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: LaunchSplash(child: Text('Home')),
      ),
    );
    expect(find.byType(AbsorbPointer), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });
}
