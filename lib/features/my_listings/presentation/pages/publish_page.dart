import 'package:sone_see_yar/shared/widgets/glass_background.dart';
import 'package:sone_see_yar/shared/widgets/frost.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sone_see_yar/core/services/taps.dart';
import 'package:sone_see_yar/core/storage/snapshots.dart';
import 'package:sone_see_yar/shared/widgets/action_bar.dart';
import 'package:sone_see_yar/l10n/strings.dart';
import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:image_picker/image_picker.dart';

import 'dart:typed_data';

import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/features/marketplace/application/providers.dart';

import '../../application/controllers/publish_controller.dart';

class PublishPage extends ConsumerStatefulWidget {
  const PublishPage({super.key});
  @override
  ConsumerState<PublishPage> createState() => _PublishState();
}

class _PublishState extends ConsumerState<PublishPage> {
  final form = GlobalKey<FormState>();
  final body = <String, dynamic>{};
  void submit() {
    final photos = ref.read(photosProvider);
    body.clear();
    final valid = form.currentState!.validate();
    if (photos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
              'Add at least one photo',
              'ဓာတ်ပုံ အနည်းဆုံး တစ်ပုံ ထည့်ပါ',
            ),
          ),
        ),
      );
      return;
    }
    if (!valid) return;
    form.currentState!.save();
    ref.read(publishProvider.notifier).submit(Map.of(body), photos);
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider);
    final slug = ref.watch(slugProvider);
    final schema = slug == null ? null : ref.watch(schemaProvider(slug));
    final towns = ref.watch(townshipsProvider);
    final offline = ref.watch(onlineProvider).value == false;
    final busy = ref.watch(
      publishProvider.select(
        (a) =>
            a.isLoading || a.value?.status == 'upload' || a.value?.id != null,
      ),
    );
    final mode = ref.watch(priceModeProvider) ?? 'fixed';
    return Scaffold(
      extendBody: true,
      bottomNavigationBar: const ActionBar(index: 2),
      appBar: AppBar(
        leadingWidth: 72,
        leading: const GlassBack(),
        title: Text(context.tr('Create listing', 'ကြော်ငြာတင်ရန်')),
      ),
      body: GlassBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (offline)
                Text(
                  context.tr(
                    'Offline · Keep this form open and submit when connected.',
                    'အင်တာနက်ရမှ တင်နိုင်ပါမည်။',
                  ),
                ),
              AbsorbPointer(
                absorbing: busy,
                child: Form(
                  key: form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: [
                      const PhotoStrip(),
                      Entry(
                        label: context.tr('Title', 'ခေါင်းစဉ်'),
                        min: 5,
                        max: 120,
                        save: (v) => body['title'] = v,
                      ),
                      categories.when(
                        loading: () => const LinearProgressIndicator(),
                        error: (_, _) => RetryPanel(
                          () => ref.invalidate(categoriesProvider),
                        ),
                        data: (data) => OptionField(
                          key: const ValueKey('category'),
                          label: context.tr('Category', 'အမျိုးအစား'),
                          choices: {for (final c in data.value) c.slug: c.name},
                          initial: slug,
                          onChange: ref.read(slugProvider.notifier).choose,
                          save: (v) => body['category'] = v,
                        ),
                      ),
                      if (schema != null)
                        schema.when(
                          skipLoadingOnReload: true,
                          loading: () => const LinearProgressIndicator(),
                          error: (_, _) => RetryPanel(
                            () => ref.invalidate(schemaProvider(slug!)),
                          ),
                          data: (data) => CategoryFields(
                            key: ValueKey(slug),
                            schema: data.value,
                            body: body,
                          ),
                        ),
                      OptionField(
                        label: context.tr('Price type', 'ဈေးနှုန်းပုံစံ'),
                        choices: {
                          'fixed': context.tr('Fixed', 'ဈေးသေ'),
                          'negotiable': context.tr(
                            'Negotiable',
                            'ညှိနှိုင်းနိုင်',
                          ),
                          'contact_for_price': context.tr(
                            'Contact for price',
                            'ဈေးမေးရန်',
                          ),
                        },
                        initial: mode,
                        onChange: ref.read(priceModeProvider.notifier).choose,
                        save: (v) => body['price_type'] = v,
                      ),
                      if (mode != 'contact_for_price')
                        Entry(
                          label: 'MMK',
                          min: 1,
                          max: 12,
                          numeric: true,
                          save: (v) => body['price'] = v,
                        ),
                      towns.when(
                        skipLoadingOnReload: true,
                        loading: () => const LinearProgressIndicator(),
                        error: (_, _) =>
                            RetryPanel(() => ref.invalidate(townshipsProvider)),
                        data: (data) => TownPicker(data.value, body),
                      ),
                      Entry(
                        label: context.tr('Description', 'အသေးစိတ်'),
                        min: 20,
                        max: 5000,
                        lines: 4,
                        save: (v) => body['description'] = v,
                      ),
                      Entry(
                        label: context.tr(
                          'Address (optional)',
                          'လိပ်စာ (မထည့်လည်းရ)',
                        ),
                        min: 0,
                        max: 255,
                        save: (v) => body['address'] = v,
                      ),
                      Entry(
                        label: context.tr(
                          'Phone (optional)',
                          'ဖုန်း (မထည့်လည်းရ)',
                        ),
                        min: 0,
                        max: 22,
                        save: (v) => body['contact_phone'] = v,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const PublishStatus(),
              if (!busy)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: blue,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_upward),
                  onPressed:
                      offline ||
                          schema?.value == null ||
                          towns.value == null ||
                          categories.value == null
                      ? null
                      : tap(submit),
                  label: Text(context.tr('Publish', 'တင်မည်')),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class PublishStatus extends ConsumerWidget {
  const PublishStatus({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(publishProvider);
    final result = state.value;
    if (state.hasError) {
      final e = state.error;
      final details = e is AppFailure ? e.details : null;
      return Text(
        details is Map && details.isNotEmpty
            ? details.values.map((v) => v is List ? v.join(' ') : v).join('\n')
            : context.tr(
                'Upload failed. Check connection and retry.',
                'မတင်နိုင်ပါ။ ထပ်ကြိုးစားပါ။',
              ),
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      );
    }
    if (state.isLoading || result?.status == 'upload') {
      return LinearProgressIndicator(value: result?.progress);
    }
    if (result == null) return const SizedBox.shrink();
    return Column(
      children: [
        Text(result.message ?? result.status ?? ''),
        FilledButton(
          onPressed: tap(() => context.go('/my_listings')),
          child: Text(context.tr('My listings', 'ကျွန်ုပ်၏ကြော်ငြာများ')),
        ),
      ],
    );
  }
}

class Entry extends StatelessWidget {
  const Entry({
    super.key,
    required this.label,
    required this.save,
    required this.min,
    required this.max,
    this.lines = 1,
    this.numeric = false,
  });
  final String label;
  final ValueChanged<String> save;
  final int min, max, lines;
  final bool numeric;
  @override
  Widget build(BuildContext context) => FormLabel(
    label,
    child: TextFormField(
      decoration: const InputDecoration(counterText: ""),
      maxLength: max,
      maxLines: lines,
      keyboardType: numeric ? TextInputType.number : null,
      validator: (text) {
        final v = text?.trim() ?? '';
        if (v.characters.length < min) {
          return context.tr('Minimum $min characters', 'အနည်းဆုံး $min လုံး');
        }
        if (numeric && v.isNotEmpty && !RegExp(r'^[0-9]+$').hasMatch(v)) {
          return context.tr('Enter digits only', 'ဂဏန်းသာရိုက်ပါ');
        }
        return null;
      },
      onSaved: (v) {
        if (v != null && v.trim().isNotEmpty) save(v.trim());
      },
    ),
  );
}

class OptionField extends StatelessWidget {
  const OptionField({
    super.key,
    required this.label,
    required this.choices,
    required this.save,
    this.onChange,
    this.initial,
    this.requiredField = true,
  });
  final String label;
  final Map<String, String> choices;
  final String? initial;
  final ValueChanged<String> save;
  final ValueChanged<String?>? onChange;
  final bool requiredField;
  @override
  Widget build(BuildContext context) => FormLabel(
    label,
    child: DropdownButtonFormField<String>(
      initialValue: initial,
      isExpanded: true,
      decoration: const InputDecoration(),
      items: [
        for (final e in choices.entries)
          DropdownMenuItem(
            value: e.key,
            child: Text(e.value, overflow: TextOverflow.ellipsis),
          ),
      ],
      onTap: tap(() {}),
      onChanged: (v) => tap(() => onChange?.call(v))(),
      validator: (v) =>
          v == null && requiredField ? context.tr('Required', 'ရွေးပါ') : null,
      onSaved: (v) {
        if (v != null) save(v);
      },
    ),
  );
}

class CategoryFields extends StatelessWidget {
  const CategoryFields({super.key, required this.schema, required this.body});
  final Fields schema, body;
  @override
  Widget build(BuildContext context) => Column(
    spacing: 12,
    children: [
      if (schema['has_condition'] == true)
        OptionField(
          label: context.tr('Condition', 'အခြေအနေ'),
          choices: {
            'new': context.tr('New', 'အသစ်'),
            'used': context.tr('Used', 'အဟောင်း'),
          },
          save: (v) => body['condition'] = v,
        ),
      for (final attr in schema['attributes'] ?? []) AttributeInput(attr, body),
    ],
  );
}

class AttributeInput extends StatelessWidget {
  const AttributeInput(this.attr, this.body, {super.key});
  final Fields attr, body;
  void save(String v) {
    body["attributes[${attr['key']}]"] = v;
  }

  @override
  Widget build(BuildContext context) {
    final requiredField = attr['is_required'] == true;
    final options = attr['options'];
    final String label = attr['name'];
    if (attr['type'] == 'boolean' || options is List && options.isNotEmpty) {
      return OptionField(
        label: label,
        requiredField: requiredField,
        choices: attr['type'] == 'boolean'
            ? {'1': context.tr('Yes', 'ဟုတ်'), '0': context.tr('No', 'မဟုတ်')}
            : {for (final o in options) o['value'].toString(): o['label']},
        save: save,
      );
    }
    return Entry(
      label: label,
      min: requiredField ? 1 : 0,
      max: 120,
      save: save,
    );
  }
}

class TownPicker extends StatelessWidget {
  const TownPicker(this.towns, this.body, {super.key});
  final Map<String, String> towns;
  final Fields body;
  @override
  Widget build(BuildContext context) => Autocomplete<String>(
    displayStringForOption: (s) => towns[s]!,
    optionsBuilder: (text) {
      final q = text.text.trim().toLowerCase();
      return towns.keys
          .where((k) => k.contains(q) || towns[k]!.toLowerCase().contains(q))
          .take(30);
    },
    onSelected: (_) => tap(() {})(),
    fieldViewBuilder: (context, controller, focus, submit) => FormLabel(
      context.tr('Township', 'မြို့နယ်'),
      child: TextFormField(
        controller: controller,
        focusNode: focus,
        onFieldSubmitted: (_) => submit(),
        decoration: InputDecoration(
          hintText: context.tr('Search township', 'မြို့နယ်ရှာရန်'),
        ),
        validator: (v) => towns.containsValue(v)
            ? null
            : context.tr('Select a township', 'မြို့နယ်ရွေးပါ'),
        onSaved: (v) => body['township'] = towns.entries
            .firstWhere((e) => e.value == v)
            .key,
      ),
    ),
  );
}

class PhotoStrip extends ConsumerWidget {
  const PhotoStrip({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final images = ref.watch(photosProvider);
    final limits = ref.watch(limitsProvider).value;
    final int max = limits?['max_listing_images'] ?? 10;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormLabel(
          context.tr('Photo', 'ပုံရွေးပါ'),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              side: BorderSide.none,
              foregroundColor: ink,
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(
              '${context.tr('Photos · first is cover', 'ဓာတ်ပုံ · ပထမပုံက မျက်နှာဖုံး')} (${images.length}/$max)',
            ),
            onPressed: images.length >= max
                ? null
                : tap(() async {
                    try {
                      await ref
                          .read(photosProvider.notifier)
                          .pick(
                            max,
                            ((limits?['max_image_size_kb'] as int?) ?? 10240) *
                                1024,
                          );
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.tr(
                                'Check photo size and access',
                                'ပုံအရွယ်အစားနှင့် ခွင့်ပြုချက် စစ်ပါ',
                              ),
                            ),
                          ),
                        );
                      }
                    }
                  }),
          ),
        ),
        if (images.isNotEmpty)
          SizedBox(
            height: 104,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: images.length,
              itemBuilder: (_, i) => Preview(
                key: ValueKey(images[i].path),
                file: images[i],
                remove: () => ref.read(photosProvider.notifier).remove(i),
              ),
            ),
          ),
      ],
    );
  }
}

class Preview extends StatefulWidget {
  const Preview({super.key, required this.file, required this.remove});
  final XFile file;
  final VoidCallback remove;
  @override
  State<Preview> createState() => _PreviewState();
}

class _PreviewState extends State<Preview> {
  late final Future<Uint8List> bytes = widget.file.readAsBytes();
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      SizedBox.square(
        dimension: 100,
        child: FutureBuilder(
          future: bytes,
          builder: (_, s) => s.hasData
              ? Image.memory(s.data!, cacheWidth: 200, fit: BoxFit.cover)
              : const Icon(Icons.image_outlined),
        ),
      ),
      Positioned(
        right: 0,
        child: IconButton.filled(
          onPressed: tap(widget.remove),
          icon: const Icon(Icons.close, size: 17),
        ),
      ),
    ],
  );
}
