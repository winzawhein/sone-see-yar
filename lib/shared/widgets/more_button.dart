import 'package:flutter/material.dart';
import 'package:sone_see_yar/core/services/taps.dart';
import 'package:sone_see_yar/l10n/strings.dart';

class MoreButton extends StatelessWidget {
  const MoreButton({
    super.key,
    required this.busy,
    required this.failed,
    required this.next,
  });
  final bool busy, failed;
  final VoidCallback next;
  @override
  Widget build(BuildContext context) => Center(
    child: TextButton(
      onPressed: busy ? null : tap(next),
      child: Text(
        busy
            ? '…'
            : failed
            ? context.tr('Retry', 'ထပ်စမ်းရန်')
            : context.tr('Load more', 'ဆက်ကြည့်ရန်'),
      ),
    ),
  );
}
