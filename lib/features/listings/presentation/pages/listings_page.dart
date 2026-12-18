import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/shared/widgets/resource_page.dart';

import '../../application/controllers/listings_controller.dart';

class ListingsPage extends ConsumerWidget {
  const ListingsPage({super.key, required this.title});
  final String title;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = listingsOverviewProvider;
    return ResourcePage(
      title: title,
      items: ref.watch(provider),
      retry: () => ref.invalidate(provider),
    );
  }
}
