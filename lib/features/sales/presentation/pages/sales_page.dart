import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/shared/widgets/resource_page.dart';

import '../../application/controllers/sales_controller.dart';

class SalesPage extends ConsumerWidget {
  const SalesPage({super.key, required this.title, required this.id});
  final String title;
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = salesOverviewProvider(id);
    return ResourcePage(
      title: title,
      items: ref.watch(provider),
      retry: () => ref.invalidate(provider),
    );
  }
}
