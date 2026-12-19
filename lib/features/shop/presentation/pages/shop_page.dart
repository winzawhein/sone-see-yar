import 'package:flutter/material.dart';

import 'shop_settings_page.dart';

/// Backwards-compatible wrapper for older route registries.
class ShopPage extends StatelessWidget {
  const ShopPage({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => const ShopSettingsPage();
}
