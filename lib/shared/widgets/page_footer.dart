import 'package:flutter/material.dart';

import '../../core/services/taps.dart';
import '../../l10n/strings.dart';
import 'glass_skeleton.dart';

/// Build only inside a lazy list or the viewport's sliver cache.
class PageFooter extends StatelessWidget {
  const PageFooter({
    super.key,
    required this.busy,
    required this.failed,
    required this.next,
    this.columns = 1,
  });
  final bool busy, failed;
  final VoidCallback next;
  final int columns;

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return Center(
        child: TextButton.icon(
          onPressed: busy ? null : tap(next),
          icon: const Icon(Icons.refresh_rounded),
          label: Text(context.tr('Retry', 'ထပ်စမ်းရန်')),
        ),
      );
    }
    if (!busy) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && identical(context.widget, this)) next();
      });
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: GlassSkeleton(
        height: columns == 1 ? 62 : 144,
        columns: columns,
        rows: 1,
      ),
    );
  }
}

class SliverPageFooter extends StatelessWidget {
  const SliverPageFooter({
    super.key,
    required this.busy,
    required this.failed,
    required this.next,
  });
  final bool busy, failed;
  final VoidCallback next;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (_, constraints) => SliverToBoxAdapter(
      child: constraints.remainingCacheExtent > 0 || busy || failed
          ? PageFooter(busy: busy, failed: failed, next: next, columns: 2)
          : const SizedBox.shrink(),
    ),
  );
}
