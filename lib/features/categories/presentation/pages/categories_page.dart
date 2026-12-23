import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/shared/widgets/resource_page.dart';

import '../../../../l10n/strings.dart';
import '../../application/controllers/categories_controller.dart';

class CategoriesPage extends ConsumerWidget {
  const CategoriesPage({super.key, required this.title});
  final String title;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = categoriesOverviewProvider;
    final items = ref
        .watch(provider)
        .whenData(
          (rows) => [
            for (final row in rows)
              (
                title: context.trTerm(row.title),
                subtitle: row.subtitle == null
                    ? null
                    : context.trTerm(row.subtitle!),
              ),
          ],
        );
    return ResourcePage(
      title: title,
      items: items,
      retry: () => ref.invalidate(provider),
    );
  }
}
