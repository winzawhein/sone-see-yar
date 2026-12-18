import 'package:sone_see_yar/shared/widgets/frost.dart';
import 'package:sone_see_yar/core/services/taps.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/strings.dart';
import 'glass_background.dart';
import '../models/summary.dart';

import 'action_bar.dart';

import 'package:go_router/go_router.dart';

class ResourcePage extends StatelessWidget {
  const ResourcePage({
    super.key,
    required this.title,
    required this.items,
    required this.retry,
    this.tab,
  });
  final int? tab;
  final String title;
  final AsyncValue<List<Summary>> items;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Scaffold(
    extendBody: tab != null,
    bottomNavigationBar: tab == null ? null : ActionBar(index: tab!),
    appBar: AppBar(
      actions: [
        if (tab == 4)
          IconButton(
            icon: const Icon(Icons.menu),
            onPressed: tap(() => context.push('/menu')),
          ),
      ],
      leadingWidth: 72,
      leading: const GlassBack(),
      title: Text(title),
    ),
    body: GlassBackground(
      child: items.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: FilledButton(
            onPressed: tap(retry),
            child: Text(
              context.tr('Could not load. Retry', 'ပြန်လည်ကြိုးစားပါ'),
            ),
          ),
        ),
        data: (rows) => rows.isEmpty
            ? Center(child: Text(context.tr('Nothing here yet', 'မရှိသေးပါ')))
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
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
