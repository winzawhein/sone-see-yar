import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/push/url_launcher_service.dart';
import '../../../../shared/widgets/glass/glass_dialog.dart';
import '../../../../shared/widgets/glass/glass_toast.dart';
import 'alerts_copy.dart';

Future<void> openExternalAnnouncement({
  required BuildContext context,
  required UrlLauncherService launcher,
  required String url,
}) async {
  final opened = await launcher.openExternal(url);
  if (opened || !context.mounted) return;
  await showAnnouncementLinkDialog(context, url);
}

Future<void> showAnnouncementLinkDialog(
  BuildContext context,
  String url,
) async {
  final copy = await showGlassDialog(
    context: context,
    title: alertsCopy(context, 'alerts.open_link_title'),
    message: url,
    confirmLabel: alertsCopy(context, 'alerts.copy'),
    cancelLabel: alertsCopy(context, 'alerts.close'),
  );
  if (!copy || !context.mounted) return;
  await Clipboard.setData(ClipboardData(text: url));
  if (context.mounted) {
    showGlassToast(
      context,
      alertsCopy(context, 'alerts.copied'),
      tone: GlassBannerTone.success,
    );
  }
}
