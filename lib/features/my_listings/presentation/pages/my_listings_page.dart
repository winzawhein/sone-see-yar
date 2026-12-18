import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/shared/widgets/resource_page.dart';

import '../../application/controllers/my_listings_controller.dart';

class MyListingsPage extends ConsumerWidget {
  const MyListingsPage({super.key, required this.title});
  final String title;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = myListingsOverviewProvider;
    return ResourcePage(
      title: title,
      items: ref.watch(provider),
      retry: () => ref.invalidate(provider),
    );
  }
}
