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
    expect(find.bySemanticsLabel('ဆုံဆည်းရာ'), findsOneWidget);
    final home = tester.element(find.text('Home'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('ဆုံဆည်းရာ'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('ဆုံဆည်းရာ'), findsNothing);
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
    expect(find.bySemanticsLabel('Sone See Yar'), findsOneWidget);
    await tester.tapAt(const Offset(120, 120));
    expect(taps, 0);
    await tester.pump(const Duration(milliseconds: 1370));
    expect(find.bySemanticsLabel('Sone See Yar'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 610));
    await tester.tapAt(const Offset(120, 120));
    expect(taps, 1);
    expect(find.bySemanticsLabel('Sone See Yar'), findsNothing);
  });

  testWidgets('words rise in sequence then stay aligned', (tester) async {
    await tester.pumpWidget(const LaunchSplash(child: Text('Home')));
    final words = [find.text('Sone '), find.text('See '), find.text('Yar')];
    await tester.pump(const Duration(milliseconds: 830));
    final y = words.map((w) => tester.getCenter(w).dy).toList();
    expect(y[0], lessThan(y[1]));
    expect(y[1], lessThan(y[2]));
    await tester.pump(const Duration(milliseconds: 800));
    final resting = words.map((w) => tester.getCenter(w).dy).toSet();
    expect(resting, hasLength(1));
    await tester.pumpAndSettle();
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
  testWidgets(
    'compact dark launch lifts the Myanmar title and finishes on time',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(260, 310));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: LaunchSplash(dark: true, burmese: true, child: Text('Home')),
        ),
      );
      final label = find.bySemanticsLabel('ဆုံဆည်းရာ');
      await tester.pump(const Duration(milliseconds: 550));
      final start = tester.getCenter(find.text('ဆုံ'));
      await tester.pump(const Duration(milliseconds: 700));
      final end = tester.getRect(label);
      expect(tester.getCenter(find.text('ဆုံ')).dy, lessThan(start.dy));
      expect(end.left, greaterThanOrEqualTo(0));
      expect(end.right, lessThanOrEqualTo(260));
      expect(end.bottom, lessThanOrEqualTo(310));
      await tester.pump(const Duration(milliseconds: 950));
      expect(tester.getRect(label), end);
      await tester.pump(const Duration(milliseconds: 610));
      expect(label, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
