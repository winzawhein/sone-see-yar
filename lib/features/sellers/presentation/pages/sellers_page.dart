import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/shared/widgets/resource_page.dart';

import '../../application/controllers/sellers_controller.dart';

class SellersPage extends ConsumerWidget {
  const SellersPage({super.key, required this.title, required this.id});
  final String title;
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = sellersOverviewProvider(id);
    return ResourcePage(
      title: title,
      items: ref.watch(provider),
      retry: () => ref.invalidate(provider),
    );
  }
}
