import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/strings.dart';
import '../../application/controllers/search_controller.dart';

class ListingSearch extends ConsumerWidget {
  const ListingSearch({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => TextFormField(
    initialValue: ref.read(searchTermProvider),
    textInputAction: TextInputAction.search,
    onFieldSubmitted: ref.read(searchTermProvider.notifier).submit,
    decoration: InputDecoration(
      prefixIcon: const Icon(Icons.search),
      hintText: context.tr('Search listings', 'ရှာဖွေရန်'),
    ),
  );
}
