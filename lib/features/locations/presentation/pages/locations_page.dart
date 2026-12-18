import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/shared/widgets/resource_page.dart';

import '../../application/controllers/locations_controller.dart';

class LocationsPage extends ConsumerWidget {
  const LocationsPage({super.key, required this.title});
  final String title;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = locationsOverviewProvider;
    return ResourcePage(
      title: title,
      items: ref.watch(provider),
      retry: () => ref.invalidate(provider),
    );
  }
}
