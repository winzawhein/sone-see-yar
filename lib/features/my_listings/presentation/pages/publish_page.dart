import 'package:sone_see_yar/app/theme/app_colors.dart';

import 'dart:async';

import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:sone_see_yar/core/validators/phone.dart';
import 'package:sone_see_yar/shared/widgets/photo_source.dart';
import 'package:sone_see_yar/shared/widgets/glass_skeleton.dart';
import 'package:sone_see_yar/shared/widgets/glass/glass_buttons.dart';

import '../../application/providers/my_listings_providers.dart';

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

final _formKeyProvider = Provider.autoDispose((ref) => GlobalKey<FormState>());

class _PublishState extends ConsumerState<PublishPage>
    with SingleTickerProviderStateMixin {
  late final _success = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    reverseDuration: const Duration(milliseconds: 240),
  );
  Timer? _dismiss;

  void _hideSuccess() {
    _dismiss?.cancel();
    if (MediaQuery.disableAnimationsOf(context)) {
      _success.value = 0;
    } else {
      _success.reverse();
    }
  }

  @override
  void dispose() {
    _dismiss?.cancel();
    _success.dispose();
    super.dispose();
  }

  final _messenger = GlobalKey<ScaffoldMessengerState>();
  void _published(String id) {
    if (!mounted || ref.read(publishProvider).asData?.value?.id != id) return;
    // Checking a previous submission must not erase a new draft.
    if (ref.read(publishProvider.notifier).submittedHere(id)) {
      body.clear();
      ref.invalidate(_formKeyProvider);
      ref.invalidate(slugProvider);
      ref.invalidate(priceModeProvider);
      ref.invalidate(photosProvider);
    }
    ref.invalidate(publishProvider);
    _dismiss?.cancel();
    _messenger.currentState?.removeCurrentSnackBar();
    if (MediaQuery.disableAnimationsOf(context)) {
      _success.value = 1;
    } else {
      _success.forward(from: 0);
    }
    _dismiss = Timer(const Duration(seconds: 4), _hideSuccess);
  }

  final body = <String, dynamic>{};
  void submit() {
    final form = ref.read(_formKeyProvider);
    final photos = ref.read(photosProvider);
    body.clear();
    FocusScope.of(context).unfocus();
    final invalid = form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      final field = invalid.first;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (field.mounted) {
          Scrollable.ensureVisible(
            field.context,
            alignment: .25,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
          );
        }
      });
      return;
    }
    if (photos.isEmpty) {
      _messenger.currentState!.showSnackBar(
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

    form.currentState!.save();
    ref.read(publishProvider.notifier).submit(Map.of(body), photos);
  }

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(_formKeyProvider);
    ref.listen(
      publishProvider.select((state) {
        final result = state.asData?.value;
        return result?.status == 'active' ? result?.id : null;
      }),
      (previous, id) {
        if (id != null && previous != id) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _published(id));
        }
      },
    );
    final categories = ref.watch(categoriesProvider);
    final slug = ref.watch(slugProvider);
    final schema = slug == null ? null : ref.watch(schemaProvider(slug));
    final towns = ref.watch(townshipsProvider);
    final pending = ref.watch(pendingListingProvider).value;
    final offline = ref.watch(onlineProvider).value == false;
    final (uploading, accepted) = ref.watch(
      publishProvider.select(
        (value) => (
          value.isLoading ||
              (!value.hasError && value.value?.status == 'upload'),
          !value.hasError && value.value?.id != null,
        ),
      ),
    );
    final busy = uploading || accepted;
    final mode = ref.watch(priceModeProvider) ?? 'fixed';
    return Stack(
      fit: StackFit.expand,
      children: [
        ScaffoldMessenger(
          key: _messenger,
          child: Scaffold(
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
                    if (!busy && pending != null && pending.isNotEmpty)
                      OutlinedButton.icon(
                        onPressed: offline
                            ? null
                            : tap(
                                () => ref
                                    .read(publishProvider.notifier)
                                    .resume(pending),
                              ),
                        icon: const Icon(Icons.cloud_sync_outlined),
                        label: Text(
                          context.tr(
                            'Check last submission',
                            'နောက်ဆုံးတင်ထားမှု စစ်ရန်',
                          ),
                        ),
                      ),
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
                        onChanged: () =>
                            ref.read(publishProvider.notifier).clearFailure(),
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
                              loading: () => const GlassSkeleton(),
                              error: (_, _) => RetryPanel(
                                () => ref.invalidate(categoriesProvider),
                              ),
                              data: (data) => OptionField(
                                key: const ValueKey('category'),
                                label: context.tr('Category', 'အမျိုးအစား'),
                                choices: {
                                  for (final c in data.value) c.slug: c.name,
                                },
                                initial: slug,
                                onChange: ref
                                    .read(slugProvider.notifier)
                                    .choose,
                                save: (v) => body['category'] = v,
                              ),
                            ),
                            if (schema != null)
                              schema.when(
                                skipLoadingOnReload: true,
                                loading: () => const GlassSkeleton(),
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
                              onChange: ref
                                  .read(priceModeProvider.notifier)
                                  .choose,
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
                              loading: () => const GlassSkeleton(),
                              error: (_, _) => RetryPanel(
                                () => ref.invalidate(townshipsProvider),
                              ),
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
                              phone: true,
                              save: (v) => body['contact_phone'] =
                                  normalizeMyanmarPhone(v),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const PublishStatus(),
                    if (!accepted || uploading)
                      GlassPrimaryButton(
                        auth: false,
                        loading: busy,
                        icon: Icons.arrow_upward,
                        onPressed:
                            offline ||
                                schema?.value == null ||
                                towns.value == null ||
                                categories.value == null
                            ? null
                            : submit,
                        label: context.tr('Publish', 'တင်မည်'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            minimum: const EdgeInsets.symmetric(horizontal: 14),
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: _PublishFlushBar(
                    animation: _success,
                    onDismiss: _hideSuccess,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PublishFlushBar extends StatelessWidget {
  const _PublishFlushBar({required this.animation, required this.onDismiss});
  final Animation<double> animation;
  final VoidCallback onDismiss;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (_, child) {
      if (animation.isDismissed) return const SizedBox.shrink();
      final value = animation.value;
      final slide = animation.status == AnimationStatus.reverse
          ? Curves.easeOutCubic.transform(value)
          : Curves.easeOutBack.transform(value);
      return FractionalTranslation(
        translation: Offset(0, -1.15 * (1 - slide)),
        child: Opacity(
          opacity: const Interval(0, .64).transform(value),
          child: child,
        ),
      );
    },
    child: Semantics(
      liveRegion: true,
      child: Material(
        type: MaterialType.transparency,
        child: Frost(
          radius: 22,
          blur: 16,
          colors: const [Color(0xf208766b), Color(0xf0135069)],
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                ScaleTransition(
                  scale: animation.drive(
                    CurveTween(
                      curve: const Interval(.24, 1, curve: Curves.easeOutBack),
                    ),
                  ),
                  child: const CircleAvatar(
                    radius: 18,
                    backgroundColor: Color(0x33ffffff),
                    child: Icon(Icons.check_rounded, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                          'Listing published successfully!',
                          'ကြော်ငြာ အောင်မြင်စွာ တင်ပြီးပါပြီ။',
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        context.tr(
                          'Buyers can now see your listing.',
                          'ဝယ်ယူသူများ သင့်ကြော်ငြာကို ကြည့်နိုင်ပါပြီ။',
                        ),
                        style: const TextStyle(
                          color: Color(0xffdbf9f4),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: tap(onDismiss),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class PublishStatus extends ConsumerWidget {
  const PublishStatus({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(publishProvider);
    final result = state.value;
    if (state.hasError) {
      final e = state.error;
      final errors = e is AppFailure
          ? e.fieldErrors
          : const <String, List<String>>{};
      final messages = <String>{
        for (final entry in errors.entries)
          switch (entry.key) {
            'contact_phone' => context.tr(
              'Check the phone number or leave it blank.',
              'ဖုန်းနံပါတ် စစ်ပါ သို့မဟုတ် အလွတ်ထားပါ။',
            ),
            'attributes.mileage_km' => context.tr(
              'Enter mileage in kilometres using numbers.',
              'မိုင်နှုန်းကို ကီလိုမီတာဖြင့် ဂဏန်းထည့်ပါ။',
            ),
            'attributes.engine_cc' => context.tr(
              'Enter engine capacity in cc using numbers.',
              'အင်ဂျင်ပါဝါကို စီစီဖြင့် ဂဏန်းထည့်ပါ။',
            ),
            _ =>
              entry.value.first.startsWith('validation.')
                  ? context.tr(
                      'Check ${entry.key.replaceAll('_', ' ')}.',
                      '${entry.key} စစ်ပါ။',
                    )
                  : entry.value.join(' '),
          },
      };
      return Text(
        messages.isNotEmpty
            ? messages.join('\n')
            : context.tr(
                'Upload failed. Check connection and retry.',
                'မတင်နိုင်ပါ။ ထပ်ကြိုးစားပါ။',
              ),
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      );
    }
    if (state.isLoading || result?.status == 'upload') {
      return Column(
        children: [
          LinearProgressIndicator(value: result?.progress),
          const SizedBox(height: 8),
          Text(
            '${context.tr('Uploading photos', 'ပုံများတင်နေသည်')}  ${((result?.progress ?? 0) * 100).round()}%',
          ),
        ],
      );
    }
    if (result == null || result.status == 'active') {
      return const SizedBox.shrink();
    }
    return Column(
      children: [
        if (result.status == 'processing') const LinearProgressIndicator(),
        Icon(
          Icons.cloud_sync_outlined,
          color: AppPalette.of(context).brand,
          size: 34,
        ),
        Text(
          result.message ??
              (result.status == 'check'
                  ? context.tr(
                      'Could not verify status. Check again.',
                      'ထပ်မံစစ်ဆေးပါ',
                    )
                  : result.status ?? ''),
          textAlign: TextAlign.center,
        ),
        if (result.status == 'failed') RepairImages(result.id!),
        if (result.status == 'failed' ||
            result.status == 'processing' ||
            result.status == 'check')
          TextButton(
            onPressed: tap(
              () => ref
                  .read(publishProvider.notifier)
                  .resume(result.id!, retry: result.status == 'failed'),
            ),
            child: Text(
              result.status == 'failed'
                  ? context.tr('Retry publication', 'ပြန်တင်မည်')
                  : context.tr('Refresh status', 'အခြေအနေစစ်ရန်'),
            ),
          ),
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
    this.phone = false,
    this.decimal = false,
  });
  final String label;
  final ValueChanged<String> save;
  final int min, max, lines;
  final bool numeric, phone, decimal;
  @override
  Widget build(BuildContext context) => FormLabel(
    label,
    child: TextFormField(
      decoration: const InputDecoration(counterText: "", errorMaxLines: 3),
      maxLength: max,
      maxLines: lines,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      inputFormatters: phone ? [FilteringTextInputFormatter.digitsOnly] : null,
      keyboardType: phone
          ? TextInputType.number
          : numeric
          ? TextInputType.numberWithOptions(decimal: decimal)
          : null,
      validator: (text) {
        final v = text?.trim() ?? '';
        if (v.characters.length < min) {
          return context.tr(
            'Minimum $min characters',
            'အနည်းဆုံး $min လုံး',
            '至少输入 $min 个字符',
          );
        }
        if (v.isEmpty) return null;
        if (phone && normalizeMyanmarPhone(v) == null) {
          return context.tr(
            'Enter a Myanmar mobile number (09XXXXXXXXX) or leave blank',
            'မြန်မာဖုန်းနံပါတ် (09XXXXXXXXX) ထည့်ပါ သို့မဟုတ် အလွတ်ထားပါ',
          );
        }
        if (decimal && !RegExp(r'^\d+(?:\.\d+)?$').hasMatch(v)) {
          return context.tr('Enter a number', 'ဂဏန်းထည့်ပါ');
        }
        if (numeric && !decimal && !RegExp(r'^[0-9]+$').hasMatch(v)) {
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
    final type = attr['type'];
    final unit = attr['unit'];
    return Entry(
      label: unit is String && unit.isNotEmpty ? '$label ($unit)' : label,
      numeric: const {'number', 'year', 'integer', 'decimal'}.contains(type),
      decimal: type == 'number' || type == 'decimal',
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
              foregroundColor: AppPalette.of(context).ink,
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
                      final source = await choosePhotoSource(context);
                      if (!context.mounted || source == null) return;
                      await ref
                          .read(photosProvider.notifier)
                          .pick(
                            max,
                            ((limits?['max_image_size_kb'] as int?) ?? 10240) *
                                1024,
                            source,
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
                key: ObjectKey(images[i]),
                cover: i == 0
                    ? null
                    : () => ref.read(photosProvider.notifier).cover(i),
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
  const Preview({
    super.key,
    required this.file,
    required this.remove,
    required this.cover,
  });
  final XFile file;
  final VoidCallback remove;
  final VoidCallback? cover;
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
        left: 0,
        bottom: 0,
        child: IconButton.filled(
          tooltip: context.tr('Set cover', 'မျက်နှာဖုံးရွေးရန်'),
          onPressed: widget.cover == null ? null : tap(widget.cover!),
          style: IconButton.styleFrom(
            disabledBackgroundColor: blue,
            disabledForegroundColor: Colors.white,
          ),
          icon: Icon(
            widget.cover == null ? Icons.star : Icons.star_border,
            size: 17,
          ),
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

class RepairImages extends ConsumerStatefulWidget {
  const RepairImages(this.id, {super.key});
  final String id;
  @override
  ConsumerState<RepairImages> createState() => _RepairImagesState();
}

class _RepairImagesState extends ConsumerState<RepairImages> {
  final busy = ValueNotifier(false);
  @override
  void dispose() {
    busy.dispose();
    super.dispose();
  }

  Future<void> repair({String? delete}) async {
    if (busy.value) return;
    busy.value = true;
    final repo = ref.read(myListingsRepositoryProvider);
    try {
      if (delete != null) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(context.tr('Remove failed photo?', 'ပုံဖယ်မည်လား')),
            actions: [
              TextButton(
                onPressed: tap(() => Navigator.pop(ctx, false)),
                child: Text(context.tr('Cancel', 'မလုပ်တော့ပါ')),
              ),
              FilledButton(
                onPressed: tap(() => Navigator.pop(ctx, true)),
                child: Text(context.tr('Remove', 'ဖယ်ရန်')),
              ),
            ],
          ),
        );
        if (!mounted || ok != true) return;
        await repo.deleteImage(widget.id, delete);
      } else {
        final source = await choosePhotoSource(context);
        if (!mounted || source == null) return;
        final image = await ImagePicker().pickImage(
          source: source,
          maxWidth: 1800,
          maxHeight: 1800,
          imageQuality: 80,
        );
        if (image == null || !mounted) return;
        if (await image.length() > 10485760) throw const FormatException();
        final bytes = await image.readAsBytes();
        if (!mounted) return;
        await repo.uploadImage(
          widget.id,
          files: {'image': (name: image.name, bytes: bytes)},
        );
      }
      if (mounted) ref.invalidate(processingPhotosProvider(widget.id));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('Could not update photos', 'ပုံပြင်မရပါ')),
          ),
        );
      }
    } finally {
      if (mounted) busy.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final photos = ref.watch(processingPhotosProvider(widget.id));
    return ValueListenableBuilder<bool>(
      valueListenable: busy,
      builder: (_, waiting, _) => Column(
        children: [
          if (waiting || photos.isLoading) const LinearProgressIndicator(),
          if (photos.hasError)
            RetryPanel(
              () => ref.invalidate(processingPhotosProvider(widget.id)),
            ),
          for (final photo in photos.value ?? <Fields>[])
            if (photo['status'] == 'failed')
              ListTile(
                title: Text(context.tr('Failed photo', 'တင်မရသောပုံ')),
                trailing: IconButton(
                  onPressed: waiting
                      ? null
                      : tap(() => repair(delete: photo['id'])),
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
          OutlinedButton.icon(
            onPressed: waiting ? null : tap(() => repair()),
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(
              context.tr('Add replacement photo', 'အစားထိုးပုံထည့်ရန်'),
            ),
          ),
        ],
      ),
    );
  }
}
