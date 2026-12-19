import 'package:sone_see_yar/shared/widgets/glass/glass_buttons.dart';
import 'package:sone_see_yar/shared/widgets/glass_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sone_see_yar/core/services/taps.dart';
import 'package:sone_see_yar/l10n/strings.dart';
import 'package:sone_see_yar/shared/widgets/frost.dart';

import '../../application/controllers/storefront.dart';
import '../../application/providers.dart';

import 'package:sone_see_yar/features/search/application/controllers/search_controller.dart';

void showRegions(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  builder: (_) => const RegionSheet(),
);
void showFilters(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => const FilterSheet(),
);

class RegionSheet extends ConsumerWidget {
  const RegionSheet({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(regionsProvider)
      .when(
        loading: () => const Padding(
          padding: EdgeInsets.all(16),
          child: GlassSkeleton(rows: 5),
        ),
        error: (_, _) => Center(
          child: TextButton(
            onPressed: tap(() => ref.invalidate(regionsProvider)),
            child: Text(context.tr('Retry', 'ထပ်စမ်းရန်')),
          ),
        ),
        data: (data) => ListView(
          children: [
            for (final entry in {
              '': context.tr('Myanmar', 'မြန်မာ'),
              ...data,
            }.entries)
              ListTile(
                title: Text(entry.value),
                onTap: tap(() {
                  final values = {...ref.read(filtersProvider)}
                    ..remove('region');
                  if (entry.key.isNotEmpty) values['region'] = entry.key;
                  ref.read(filtersProvider.notifier).apply(values);
                  Navigator.pop(context);
                }),
              ),
          ],
        ),
      );
}

class FilterSheet extends ConsumerStatefulWidget {
  const FilterSheet({super.key});
  @override
  ConsumerState<FilterSheet> createState() => _FilterState();
}

class _FilterState extends ConsumerState<FilterSheet> {
  final form = GlobalKey<FormState>();
  late final values = {...ref.read(filtersProvider)};
  void save(String key, String? s) {
    if (s == null || s.isEmpty) {
      values.remove(key);
    } else {
      values[key] = s;
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        18,
        0,
        18,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Form(
        key: form,
        child: Column(
          spacing: 14,
          children: [
            Text(
              context.tr('Filters', 'စစ်ထုတ်ရန်'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            for (final k in ['price_min', 'price_max'])
              TextFormField(
                initialValue: values[k],
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: k == 'price_min'
                      ? context.tr('Minimum MMK', 'အနည်းဆုံး')
                      : context.tr('Maximum MMK', 'အများဆုံး'),
                ),
                validator: (v) =>
                    v != null && v.isNotEmpty && (int.tryParse(v) ?? -1) < 0
                    ? 'MMK'
                    : null,
                onSaved: (v) => save(k, v),
              ),
            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                labelText: context.tr('Condition', 'အခြေအနေ'),
              ),
              initialValue: values['condition'] ?? '',
              items: [
                for (final pair in [
                  ('', context.tr('All', 'အားလုံး')),
                  ('new', context.tr('New', 'အသစ်')),
                  ('used', context.tr('Used', 'အဟောင်း')),
                ])
                  DropdownMenuItem(value: pair.$1, child: Text(pair.$2)),
              ],
              onTap: tap(() {}),
              onChanged: (s) => tap(() => save('condition', s))(),
            ),
            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                labelText: context.tr('Sort by', 'စီရန်'),
              ),
              initialValue: values['sort'] ?? 'newest',
              items: [
                for (final option in [
                  ('newest', context.tr('Newest', 'အသစ်ဆုံး')),
                  ('relevance', context.tr('Relevance', 'အကိုက်ညီဆုံး')),
                  ('price_asc', context.tr('Lowest price', 'ဈေးအနည်းဆုံး')),
                  ('price_desc', context.tr('Highest price', 'ဈေးအများဆုံး')),
                ])
                  DropdownMenuItem(value: option.$1, child: Text(option.$2)),
              ],
              onTap: tap(() {}),
              onChanged: (v) => tap(() => save('sort', v))(),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: tap(() {
                    resetSearch(ref);
                    Navigator.pop(context);
                  }),
                  child: Text(context.tr('Reset', 'ပြန်စရန်')),
                ),
                FilledButton(
                  onPressed: tap(() {
                    if (form.currentState!.validate()) {
                      form.currentState!.save();
                      if ((int.tryParse(values['price_min'] ?? '') ?? 0) >
                          (int.tryParse(values['price_max'] ?? '') ??
                              999999999999)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.tr(
                                'Minimum price exceeds maximum',
                                'ဈေးနှုန်းပြန်စစ်ပါ',
                              ),
                            ),
                          ),
                        );
                        return;
                      }
                      ref.read(filtersProvider.notifier).apply(values);
                      Navigator.pop(context);
                    }
                  }),
                  child: Text(context.tr('Apply', 'စစ်ထုတ်ရန်')),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

void resetSearch(WidgetRef ref) {
  ref.read(filtersProvider.notifier).apply({});
  ref.read(categoryFilterProvider.notifier).select(null);
  ref.read(searchTermProvider.notifier).submit('');
}

class CategoryStrip extends ConsumerWidget {
  const CategoryStrip({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(categoryFilterProvider);
    final names = [
      context.tr('Tech', 'ဖုန်း'),
      context.tr('Vehicles', 'ယာဉ်များ'),
      context.tr('Home', 'ပရိဘောဂ'),
      context.tr('Fashion', 'ဖက်ရှင်'),
      context.tr('All', 'အားလုံး'),
    ];
    const slugs = [
      'mobile-electronics',
      'vehicles',
      'home-furniture',
      'fashion-accessories',
      null,
    ];
    const icons = [
      LucideIcons.smartphone,
      LucideIcons.carFront,
      LucideIcons.armchair,
      LucideIcons.shirt,
      LucideIcons.layoutGrid,
    ];
    const colors = [
      Color(0xff007e73),
      Color(0xff4165aa),
      Color(0xffad6627),
      Color(0xffa55276),
      Color(0xff007e73),
    ];
    final size = MediaQuery.sizeOf(context).width <= 365 ? 45.0 : 52.0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 21, 10, 22),
      child: Row(
        children: [
          for (var i = 0; i < 5; i++)
            Expanded(
              child: PressScale(
                onTap: () {
                  resetSearch(ref);
                  if (i == 4) {
                    showModalBottomSheet<void>(
                      context: context,
                      showDragHandle: true,
                      builder: (_) => const CategorySheet(),
                    );
                  } else {
                    ref.read(categoryFilterProvider.notifier).select(slugs[i]);
                  }
                },
                child: Column(
                  children: [
                    Container(
                      key: ValueKey("category-$i"),
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(19),
                        color: colors[i].withValues(alpha: .25),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x12233d75),
                            blurRadius: 17,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Frost(
                        radius: 19,
                        rim: selected != null && selected == slugs[i]
                            ? colors[i].toARGB32()
                            : 0xeeffffff,
                        shadow: false,
                        colors: const [
                          Color(0xfaffffff),
                          Color(0x45ffffff),
                          Color(0x77ffffff),
                        ],
                        child: Center(
                          child: Icon(
                            icons[i],
                            color: colors[i],
                            size: 23,
                            shadows: const [
                              Shadow(
                                color: Color(0x26213960),
                                blurRadius: 5,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      names[i],
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.7,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class CategorySheet extends ConsumerWidget {
  const CategorySheet({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(categoriesProvider)
      .when(
        loading: () => const Padding(
          padding: EdgeInsets.all(16),
          child: GlassSkeleton(rows: 5),
        ),
        error: (_, _) => Center(
          child: TextButton(
            onPressed: tap(() => ref.invalidate(categoriesProvider)),
            child: Text(context.tr('Retry', 'ထပ်စမ်းရန်')),
          ),
        ),
        data: (data) => ListView(
          children: [
            ListTile(
              title: Text(context.tr('All categories', 'အားလုံး')),
              onTap: tap(() => Navigator.pop(context)),
            ),
            for (final c in data.value)
              ListTile(
                title: Text(c.name),
                onTap: tap(() {
                  ref.read(categoryFilterProvider.notifier).select(c.slug);
                  Navigator.pop(context);
                }),
              ),
          ],
        ),
      );
}
