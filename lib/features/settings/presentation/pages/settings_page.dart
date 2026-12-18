import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/shared/widgets/resource_page.dart';

import '../../application/controllers/settings_controller.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key, required this.title, this.tab});
  final String title;
  final int? tab;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = settingsOverviewProvider;
    return ResourcePage(
      tab: tab,
      title: title,
      items: ref.watch(provider),
      retry: () => ref.invalidate(provider),
    );
  }
}
