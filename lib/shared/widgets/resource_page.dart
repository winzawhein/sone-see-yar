import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/strings.dart';
import 'glass_background.dart';
import '../models/summary.dart';

class ResourcePage extends StatelessWidget {
  const ResourcePage({
    super.key,
    required this.title,
    required this.items,
    required this.retry,
  });
  final String title;
  final AsyncValue<List<Summary>> items;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: GlassBackground(
      child: items.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: FilledButton(
            onPressed: retry,
            child: Text(
              context.tr('Could not load. Retry', 'ပြန်လည်ကြိုးစားပါ'),
            ),
          ),
        ),
        data: (rows) => rows.isEmpty
            ? Center(child: Text(context.tr('Nothing here yet', 'မရှိသေးပါ')))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: rows.length,
                itemBuilder: (_, i) => Card(
                  elevation: 0,
                  color: Colors.white70,
                  child: ListTile(
                    title: Text(rows[i].title),
                    subtitle: rows[i].subtitle == null
                        ? null
                        : Text(rows[i].subtitle!),
                  ),
                ),
              ),
      ),
    ),
  );
}
