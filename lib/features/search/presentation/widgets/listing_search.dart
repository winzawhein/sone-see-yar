import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sone_see_yar/core/services/taps.dart';
import 'package:sone_see_yar/l10n/strings.dart';
import 'package:sone_see_yar/shared/widgets/frost.dart';

import '../../application/controllers/search_controller.dart';

import 'package:sone_see_yar/features/marketplace/presentation/widgets/store_filters.dart';

class ListingSearch extends ConsumerWidget {
  const ListingSearch({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final term = ref.watch(searchTermProvider);
    return Frost(
      blur: 10,
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            const SizedBox(width: 18),
            const Icon(LucideIcons.search, size: 20, color: ink),
            const SizedBox(width: 9),
            Expanded(
              child: TextFormField(
                key: ValueKey(term),
                initialValue: term,
                textInputAction: TextInputAction.search,
                onFieldSubmitted: (q) => tap(
                  () => ref.read(searchTermProvider.notifier).submit(q),
                )(),
                decoration: InputDecoration.collapsed(
                  hintText: context.tr(
                    'Search products and services...',
                    'ပစ္စည်းနှင့် ဝန်ဆောင်မှုများ ရှာရန်',
                  ),
                  hintStyle: const TextStyle(
                    fontSize: 13,
                    color: Color(0xff46516a),
                  ),
                ),
              ),
            ),
            if (term.isNotEmpty)
              IconButton(
                onPressed: tap(
                  () => ref.read(searchTermProvider.notifier).submit(''),
                ),
                icon: const Icon(LucideIcons.x, size: 18),
              ),
            GestureDetector(
              onTap: tap(() => showFilters(context)),
              child: Container(
                width: 40,
                height: 38,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x165576bc),
                ),
                child: const Icon(
                  LucideIcons.slidersHorizontal,
                  size: 20,
                  color: ink,
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
        ),
      ),
    );
  }
}
