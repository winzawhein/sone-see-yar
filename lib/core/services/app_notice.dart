import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/language.dart';
import '../push/push_payload.dart';

enum InAppNoticeKind { push, info, success, warning, error }

class InAppNotice {
  const InAppNotice({
    required this.kind,
    required this.title,
    this.body,
    this.payload,
  });

  final InAppNoticeKind kind;
  final String title;
  final String? body;
  final PushPayload? payload;

  bool get isPush => kind == InAppNoticeKind.push && payload != null;
}

final inAppNoticeProvider =
    NotifierProvider<InAppNoticeController, InAppNotice?>(
      InAppNoticeController.new,
    );

class InAppNoticeController extends Notifier<InAppNotice?> {
  Timer? _timer;

  @override
  InAppNotice? build() {
    ref.onDispose(() {
      _timer?.cancel();
      _timer = null;
    });
    return null;
  }

  void showPush(PushPayload payload) {
    final locale = ref.read(languageProvider);
    final fallbackTitle = locale == 'zh' ? '新通知' : locale == 'my' ? 'အသိပေးချက်အသစ်' : 'New alert';
    final title = payload.title?.trim();
    final body = payload.body?.trim();
    _show(
      InAppNotice(
        kind: InAppNoticeKind.push,
        title: title == null || title.isEmpty ? fallbackTitle : title,
        body: body == null || body.isEmpty ? null : body,
        payload: payload,
      ),
      const Duration(seconds: 5),
    );
  }

  void showMessage(
    String message, {
    InAppNoticeKind kind = InAppNoticeKind.info,
    Duration? duration,
  }) {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return;
    _show(
      InAppNotice(kind: kind, title: trimmed),
      duration ?? const Duration(milliseconds: 4500),
    );
  }

  void _show(InAppNotice notice, Duration duration) {
    _timer?.cancel();
    if (ref.mounted) state = notice;
    _timer = Timer(duration, () {
      _timer = null;
      if (ref.mounted) state = null;
    });
  }

  void dismiss() {
    _timer?.cancel();
    _timer = null;
    if (ref.mounted) state = null;
  }
}
