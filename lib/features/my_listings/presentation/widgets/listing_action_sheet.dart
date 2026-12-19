import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_list_row.dart';
import '../../../../shared/widgets/glass/glass_sheet.dart';

enum ListingActionType {
  edit,
  retryPublish,
  markSold,
  hide,
  showAgain,
  feature,
  delete,
}

Future<ListingActionType?> showListingActionSheet({
  required BuildContext context,
  required List<ListingActionType> actions,
}) {
  return showGlassBottomSheet<ListingActionType>(
    context: context,
    title: context.tr('Listing actions', 'ကြော်ငြာ လုပ်ဆောင်ချက်များ'),
    builder: (sheetContext) => _ActionList(actions: actions),
  );
}

class _ActionList extends StatelessWidget {
  const _ActionList({required this.actions});
  final List<ListingActionType> actions;

  @override
  Widget build(BuildContext context) {
    final labels = {
      ListingActionType.edit: (context.tr('Edit', 'ပြင်ရန်'), LucideIcons.pencil),
      ListingActionType.retryPublish: (
        context.tr('Retry publish', 'ပြန်တင်ရန်'),
        LucideIcons.refreshCw,
      ),
      ListingActionType.markSold: (
        context.tr('Mark sold', 'ရောင်းပြီးအဖြစ် မှတ်ရန်'),
        LucideIcons.badgeCheck,
      ),
      ListingActionType.hide: (context.tr('Hide', 'ဖျောက်ရန်'), LucideIcons.eyeOff),
      ListingActionType.showAgain: (
        context.tr('Show again', 'ပြန်ပြရန်'),
        LucideIcons.eye,
      ),
      ListingActionType.feature: (
        context.tr('Feature', 'ထိပ်တင်ရန်'),
        LucideIcons.sparkles,
      ),
      ListingActionType.delete: (context.tr('Delete', 'ဖျက်ရန်'), LucideIcons.trash2),
    };
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < actions.length; i++)
            GlassListRow(
              title: labels[actions[i]]!.$1,
              leading: GlassIconTile(icon: labels[actions[i]]!.$2),
              showDivider: i < actions.length - 1,
              onTap: () => Navigator.of(context).pop(actions[i]),
            ),
        ],
      ),
    );
  }
}

/// Helper used by listing rows to navigate to the edit screen.
Future<void> openListingEditor(BuildContext context, String listingId) async {
  await GoRouter.of(
    context,
  ).push('/profile/listings/$listingId/edit');
}
