import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../domain/entities/notification_item.dart';
import '../utils/alerts_copy.dart';
import 'alert_type_icon.dart';

class AlertRow extends StatelessWidget {
  const AlertRow({
    super.key,
    required this.item,
    required this.onTap,
    this.pending = false,
  });

  final NotificationItem item;
  final VoidCallback onTap;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final locale = alertsLocale(context);
    final timestamp = formatAlertTimestamp(item.createdAt, locale);
    final unread = !item.isRead;
    final semantics = [
      alertsCopy(context, unread ? 'alerts.unread' : 'alerts.read'),
      if (item.title.trim().isNotEmpty) item.title.trim(),
      if (item.body.trim().isNotEmpty) item.body.trim(),
      if (timestamp.isNotEmpty) timestamp,
    ].join('. ');
    final colors = unread
        ? [
            for (final color in palette.ice)
              Color.alphaBlend(
                palette.isDark
                    ? const Color(0x1f92caff)
                    : const Color(0x14688fff),
                color,
              ),
          ]
        : palette.ice;
    return Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: PressScale(
        onTap: onTap,
        child: GlassPanel(
          radius: 20,
          blur: 18,
          colors: colors,
          rim: palette.rim,
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AlertIconTile(type: item.type),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (unread) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: palette.brand,
                                boxShadow: [
                                  BoxShadow(
                                    color: palette.brand.withValues(
                                      alpha: 0.35,
                                    ),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                        ],
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.ink,
                              fontSize: 14.5,
                              fontWeight: unread
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              height: 1.35,
                            ),
                          ),
                        ),
                        if (pending) ...[
                          const SizedBox(width: 8),
                          SizedBox.square(
                            dimension: 13,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.8,
                              color: palette.brand,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (item.body.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.body,
                        maxLines: 6,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.muted,
                          fontSize: 13.5,
                          height: 1.5,
                        ),
                      ),
                    ],
                    if (timestamp.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        timestamp,
                        style: TextStyle(
                          color: palette.muted,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
