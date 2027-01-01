import 'package:sone_see_yar/core/services/taps.dart';

import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/strings.dart';
import '../../application/controllers/maintenance_controller.dart';

const _navy = Color(0xFF163957);
const _amber = Color(0xFFF5A623);

/// 503 MAINTENANCE ရတဲ့အခါ ပြမယ့် screen။
/// [message] = API ကပြန်တဲ့ maintenance.message
/// [onRetry] = GET /config ပြန်ခေါ်မယ့် function
class MaintenanceScreen extends ConsumerStatefulWidget {
  const MaintenanceScreen({
    super.key,
    required this.onRetry,
    this.message,
    this.endsAt,
  });
  final Future<void> Function() onRetry;
  final String? message;

  /// ပြန်ဖွင့်မယ့်အချိန် (API ရဲ့ ISO 8601 UTC)။ null ဆို အချိန်မပြပါ
  final DateTime? endsAt;

  @override
  ConsumerState<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends ConsumerState<MaintenanceScreen>
    with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Animation ပိတ်ထားတဲ့ ဖုန်းဆို ရပ်ထားမယ်
    if (MediaQuery.of(context).disableAnimations) {
      _anim.stop();
    } else if (!_anim.isAnimating) {
      _anim.repeat();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Future<void> _retry() async {
    try {
      await widget.onRetry();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr(
                'Still can’t connect. Please try again shortly.',
                'ချိတ်ဆက်လို့ မရသေးပါ။ ခဏနေမှ ထပ်ကြိုးစားပါ။',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(
      maintenanceProvider.select((state) => state.retrying),
    );
    final serverMessage = widget.message?.trim();
    final message = serverMessage == null || serverMessage.isEmpty
        ? context.tr(
            'We’re improving our server. Please check back shortly.',
            'ပိုကောင်းအောင် Server ကို ပြုပြင်နေပါတယ်။ ခဏနေမှ ပြန်ဝင်ကြည့်ပေးပါ။',
          )
        : serverMessage;
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF081A2C), _navy, Color(0xFF235B7E)],
          ),
        ),
        child: CustomPaint(
          painter: _OrbPainter(_anim),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Column(
                    children: [
                      AspectRatio(
                        aspectRatio: 320 / 260,
                        child: CustomPaint(
                          painter: _ShopPainter(
                            _anim,
                            context.tr(
                              'Under maintenance',
                              'ပြင်ဆင်နေသည်',
                              '维护中',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _glassCard(context, message: message, loading: loading),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _glassCard(
    BuildContext context, {
    required String message,
    required bool loading,
  }) => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: .22),
              Colors.white.withValues(alpha: .06),
            ],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withValues(alpha: .35)),
        ),
        child: Column(
          children: [
            Text(
              context.tr(
                'Our shop is under maintenance',
                'ဆိုင်ကို ခဏ ပြင်ဆင်နေပါတယ်',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                height: 1.7,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, height: 2),
            ),
            if (widget.endsAt != null) ...[
              const SizedBox(height: 14),
              _Countdown(endsAt: widget.endsAt!, onDone: _retry),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: loading ? null : tap(_retry),
                style: FilledButton.styleFrom(
                  backgroundColor: _amber,
                  foregroundColor: _navy,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  loading
                      ? context.tr('Checking…', 'စစ်ဆေးနေပါတယ်…')
                      : context.tr('Try again', 'ထပ်ကြိုးစားမယ်'),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Countdown extends ConsumerWidget {
  const _Countdown({required this.endsAt, required this.onDone});
  final DateTime endsAt;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final countdown = ref.watch(maintenanceCountdownProvider(endsAt));
    ref.listen(maintenanceCountdownProvider(endsAt), (_, next) {
      final left = next.value;
      if (left != null && left <= Duration.zero) onDone();
    });
    final left = countdown.value ?? endsAt.difference(DateTime.now());
    if (left <= Duration.zero) {
      return Text(
        context.tr('Reopening soon', 'မကြာမီ ပြန်ဖွင့်ပါမယ်', '即将恢复开放'),
        style: const TextStyle(color: _amber, fontWeight: FontWeight.bold),
      );
    }
    final end = endsAt.toLocal();
    final at = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(end));
    String two(int n) => n.toString().padLeft(2, '0');

    Widget unit(int value, String label) => Container(
      width: 72,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .14),
        border: Border.all(color: Colors.white.withValues(alpha: .3)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            two(value),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );

    final date = '${end.day}/${end.month}/${end.year}';
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            unit(left.inHours, context.tr('Hours', 'နာရီ', '小时')),
            unit(left.inMinutes % 60, context.tr('Minutes', 'မိနစ်', '分钟')),
            unit(left.inSeconds % 60, context.tr('Seconds', 'စက္ကန့်', '秒')),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          context.tr(
            'Back at $date, $at',
            'ပြန်ဖွင့်မယ့်အချိန် - $date၊ $at',
            '重新开放时间：$date $at',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
      ],
    );
  }
}

/// Glass card နောက်က ရွေ့နေတဲ့ အရောင်လုံးများ
class _OrbPainter extends CustomPainter {
  _OrbPainter(this.t) : super(repaint: t);
  final Animation<double> t;

  @override
  void paint(Canvas c, Size s) {
    final v = t.value * 2 * pi;
    void orb(double x, double y, double r, Color color) {
      final center = Offset(
        s.width * x + cos(v) * 30,
        s.height * y + sin(v) * 40,
      );
      c.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: center, radius: r)),
      );
    }

    orb(.1, .2, 180, _amber.withValues(alpha: .8));
    orb(.95, .55, 210, const Color(0xFF3FD0E0).withValues(alpha: .65));
    orb(.25, .85, 190, const Color(0xFFFF7A8A).withValues(alpha: .55));
  }

  @override
  bool shouldRepaint(_OrbPainter old) => false;
}

class _ShopPainter extends CustomPainter {
  _ShopPainter(this.t, this.signLabel) : super(repaint: t);
  final Animation<double> t;
  final String signLabel;

  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 320);
    final v = t.value * 2 * pi; // 12 စက္ကန့် တစ်ပတ်
    Paint fill(Color color) => Paint()..color = color;
    Paint line(Color color, double w) => Paint()
      ..color = color
      ..strokeWidth = w
      ..style = PaintingStyle.stroke;
    void box(double x, double y, double w, double h, double r, Color color) =>
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(r),
          ),
          fill(color),
        );
    Path poly(List<double> p) => Path()
      ..addPolygon([
        for (var i = 0; i < p.length; i += 2) Offset(p[i], p[i + 1]),
      ], true);

    // ဆိုင် + shutter
    void pane(double x, double y, double w, double h, double r) {
      final rect = Rect.fromLTWH(x, y, w, h);
      final shape = RRect.fromRectAndRadius(rect, Radius.circular(r));
      c.drawRRect(
        shape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: .35),
              Colors.white.withValues(alpha: .08),
            ],
          ).createShader(rect),
      );
      c.drawRRect(shape, line(Colors.white.withValues(alpha: .55), 1.2));
    }

    c.drawOval(
      const Rect.fromLTWH(40, 226, 240, 20),
      fill(Colors.black.withValues(alpha: .2)),
    );
    pane(70, 80, 180, 154, 14);
    pane(88, 112, 144, 122, 8);
    for (var y = 132.0; y <= 212; y += 20) {
      c.drawLine(
        Offset(88, y),
        Offset(232, y),
        line(Colors.white.withValues(alpha: .3), 2),
      );
    }

    // အမိုး
    c.drawPath(
      poly([66, 58, 254, 58, 268, 92, 52, 92]),
      fill(Colors.white.withValues(alpha: .3)),
    );
    c.drawPath(poly([99, 58, 130, 58, 127, 92, 91, 92]), fill(_amber));
    c.drawPath(poly([175, 58, 206, 58, 220, 92, 183, 92]), fill(_amber));
    for (var x = 52.0; x < 260; x += 36) {
      c.drawArc(
        Rect.fromLTWH(x, 78, 36, 28),
        0,
        pi,
        true,
        fill(Colors.white.withValues(alpha: .3)),
      );
    }

    // လွှဲနေတဲ့ ဆိုင်းဘုတ်
    c.save();
    c.translate(160, 112);
    c.rotate(sin(v * 3) * .1);
    c.drawPath(
      Path()
        ..moveTo(-32, 38)
        ..lineTo(0, 0)
        ..lineTo(32, 38),
      line(Colors.white70, 2),
    );
    box(-48, 36, 96, 40, 10, _amber);
    final text = TextPainter(
      text: TextSpan(
        text: signLabel,
        style: const TextStyle(
          color: _navy,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(c, Offset(-text.width / 2, 56 - text.height / 2));
    c.restore();

    // ဂီယာ
    void gear(double x, double y, double r, Color color, double angle) {
      c.save();
      c.translate(x, y);
      c.rotate(angle);
      for (var i = 0; i < 8; i++) {
        box(-r * .18, -r * 1.25, r * .36, r * .5, 2, color);
        c.rotate(pi / 4);
      }
      c.drawCircle(Offset.zero, r * .7, line(color, r * .45));
      c.restore();
    }

    gear(262, 188, 24, Colors.white.withValues(alpha: .7), v * 2);
    gear(232, 218, 15, _amber, -v * 3);

    // မျောနေတဲ့ glass card (ဈေးခြင်း + tag)
    final dy = sin(v * 2) * 6;
    pane(14, 140 + dy, 44, 44, 12);
    c.drawPath(
      poly([25, 158 + dy, 47, 158 + dy, 44, 176 + dy, 28, 176 + dy]),
      line(Colors.white, 3),
    );
    c.drawArc(
      Rect.fromLTWH(30, 151 + dy, 12, 14),
      pi,
      pi,
      false,
      line(Colors.white, 3),
    );
    pane(262, 20 - dy, 44, 44, 12);
    c.drawPath(
      poly([
        273,
        33 - dy,
        286,
        33 - dy,
        297,
        44 - dy,
        284,
        57 - dy,
        273,
        46 - dy,
      ]),
      fill(_amber),
    );
    c.drawCircle(Offset(279, 39 - dy), 2.5, fill(Colors.white));
  }

  @override
  bool shouldRepaint(_ShopPainter old) => old.signLabel != signLabel;
}
