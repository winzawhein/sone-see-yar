import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/models/payload.dart';
import '../../../../shared/widgets/frost.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_chip.dart';
import '../../../../shared/widgets/glass/glass_field.dart';
import '../../../../shared/widgets/glass/glass_states.dart';
import '../../../../shared/widgets/glass_skeleton.dart';
import '../../../../shared/widgets/photo_source.dart';
import '../../../auth/application/providers/auth_providers.dart'
    show regionsTreeProvider;
import '../../../auth/data/models/region_tree_dto.dart';
import '../../../marketplace/application/providers.dart'
    show categoriesProvider;
import '../../../marketplace/domain/marketplace.dart' show Category;
import '../../application/controllers/publish_controller.dart';
import '../../application/controllers/publish_wizard_controller.dart';

typedef _Choice = ({String value, String label});

String? publishErrorText(BuildContext context, String? code) {
  if (code == null) return null;
  return switch (code) {
    'required' => context.tr('Required', 'ရွေးပါ'),
    'title_min' => context.tr('Minimum 5 characters', 'အနည်းဆုံး 5 လုံး'),
    'title_max' => context.tr(
      'Use 120 characters or fewer',
      'လုံးရေ 120 သို့မဟုတ် ထိုထက်နည်း သုံးပါ',
    ),
    'description_min' => context.tr(
      'Minimum 20 characters',
      'အနည်းဆုံး 20 လုံး',
    ),
    'description_max' => context.tr(
      'Use 5000 characters or fewer',
      'လုံးရေ 5000 သို့မဟုတ် ထိုထက်နည်း သုံးပါ',
    ),
    'price_required' => context.tr('Enter a price', 'ဈေးနှုန်းထည့်ပါ'),
    'price_digits' => context.tr('Enter digits only', 'ဂဏန်းသာရိုက်ပါ'),
    'price_max' => context.tr(
      'Enter a smaller price',
      'ဈေးနှုန်း လျှော့ထည့်ပါ',
    ),
    'condition_required' => context.tr(
      'Choose the condition',
      'အခြေအနေ ရွေးပါ',
    ),
    'select_one' => context.tr('Choose at least one', 'အနည်းဆုံး တစ်ခု ရွေးပါ'),
    'invalid' => context.tr(
      'Choose a valid option',
      'မှန်ကန်သော ရွေးချယ်မှု ရွေးပါ',
    ),
    'number' => context.tr('Enter a number', 'ဂဏန်းထည့်ပါ'),
    'year' => context.tr('Enter a valid year', 'မှန်ကန်သော နှစ်ထည့်ပါ'),
    'too_long' => context.tr('Too long', 'ရှည်လွန်းသည်'),
    'phone_invalid' => context.tr(
      'Enter a Myanmar mobile number (09XXXXXXXXX) or leave blank',
      'မြန်မာဖုန်းနံပါတ် (09XXXXXXXXX) ထည့်ပါ သို့မဟုတ် အလွတ်ထားပါ',
    ),
    'photos_required' => context.tr(
      'Add at least one photo',
      'ဓာတ်ပုံ အနည်းဆုံး တစ်ပုံ ထည့်ပါ',
    ),
    _ => context.tr('Check this field', 'ဤအကွက်ကို စစ်ပါ'),
  };
}

({IconData icon, Color color}) categoryVisual(String slug) => switch (slug) {
  'mobile-electronics' => (
    icon: LucideIcons.smartphone,
    color: const Color(0xff007e73),
  ),
  'vehicles' => (icon: LucideIcons.carFront, color: const Color(0xff4165aa)),
  'home-furniture' => (
    icon: LucideIcons.armchair,
    color: const Color(0xffad6627),
  ),
  'construction-materials' => (
    icon: LucideIcons.hardHat,
    color: const Color(0xffad6627),
  ),
  'machinery' => (icon: LucideIcons.settings, color: const Color(0xff4165aa)),
  'fashion-accessories' => (
    icon: LucideIcons.shirt,
    color: const Color(0xffa55276),
  ),
  'general-goods' => (
    icon: LucideIcons.package,
    color: const Color(0xff007e73),
  ),
  'real-estate' => (icon: LucideIcons.house, color: const Color(0xff8151b2)),
  'jobs' => (icon: LucideIcons.briefcase, color: const Color(0xff4165aa)),
  'services' => (icon: LucideIcons.wrench, color: const Color(0xff007e73)),
  _ => (icon: LucideIcons.tag, color: const Color(0xff4165aa)),
};

class PublishStepHeader extends StatelessWidget {
  const PublishStepHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final myanmar = Localizations.localeOf(context).languageCode == 'my';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null && eyebrow!.isNotEmpty) ...[
                Text(
                  eyebrow!,
                  style: TextStyle(
                    color: palette.brand,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Text(
                title,
                style: TextStyle(
                  color: palette.ink,
                  fontSize: myanmar ? 21 : 23,
                  fontWeight: FontWeight.w700,
                  letterSpacing: myanmar ? 0 : -0.55,
                  height: myanmar ? 1.65 : 1.25,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle!,
                  style: TextStyle(
                    color: palette.authHint,
                    fontSize: 13.5,
                    height: myanmar ? 1.65 : 1.5,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 10),
          Padding(padding: const EdgeInsets.only(top: 2), child: trailing),
        ],
      ],
    );
  }
}

class PublishPrimaryButton extends StatelessWidget {
  const PublishPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final interactive = onPressed != null && !loading;
    final active = interactive || loading;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final myanmar = Localizations.localeOf(context).languageCode == 'my';
    final radius = BorderRadius.circular(18);
    return Semantics(
      button: true,
      enabled: interactive,
      label: label,
      child: PressScale(
        enabled: interactive,
        onTap: interactive ? onPressed : null,
        child: AnimatedContainer(
          duration: reduced ? Duration.zero : const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          height: 54,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: active
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [palette.authCtaStart, palette.authCtaEnd],
                  )
                : null,
            color: active
                ? null
                : palette.isDark
                ? const Color(0x1affffff)
                : const Color(0xb8ffffff),
            border: Border.all(
              color: active
                  ? Colors.white.withValues(alpha: 0.32)
                  : palette.isDark
                  ? const Color(0x24ffffff)
                  : const Color(0xccffffff),
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: palette.authCtaStart.withValues(
                        alpha: palette.isDark ? 0.36 : 0.28,
                      ),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (active)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0, 0.42, 1],
                            colors: [
                              Colors.white.withValues(alpha: 0.22),
                              Colors.white.withValues(alpha: 0),
                              Colors.white.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (loading) ...[
                        const SizedBox.square(
                          dimension: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.1,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 10),
                      ] else if (icon != null) ...[
                        Icon(
                          icon,
                          size: 19,
                          color: active ? Colors.white : palette.muted,
                        ),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: active ? Colors.white : palette.muted,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: myanmar ? 0 : -0.1,
                            height: myanmar ? 1.55 : 1.25,
                          ),
                        ),
                      ),
                      if (!loading && icon == null) ...[
                        const SizedBox(width: 10),
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: active
                                ? Colors.white.withValues(alpha: 0.20)
                                : palette.isDark
                                ? const Color(0x14ffffff)
                                : const Color(0x14000000),
                            border: Border.all(
                              color: active
                                  ? Colors.white.withValues(alpha: 0.28)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Icon(
                            LucideIcons.arrowRight,
                            size: 15,
                            color: active ? Colors.white : palette.muted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepPage extends StatelessWidget {
  const _StepPage({required this.header, required this.child, this.gap = 16});

  final PublishStepHeader header;
  final Widget child;
  final double gap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      header,
      SizedBox(height: gap),
      child,
    ],
  );
}

class _StepPanel extends StatelessWidget {
  const _StepPanel({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Frost(
      radius: 26,
      blur: 26,
      rim: palette.authBorder.toARGB32(),
      colors: palette.isDark
          ? const [Color(0xd9233654), Color(0xc9172741)]
          : const [Color(0xe8f8faff), Color(0xcfe9f1ff)],
      shadowColor: palette.isDark
          ? const Color(0x44000000)
          : const Color(0x1f2a58a8),
      shadowBlur: 28,
      shadowOffset: const Offset(0, 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
        child: child,
      ),
    );
  }
}

class CategoryStep extends ConsumerWidget {
  const CategoryStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final wizard = ref.watch(publishWizardProvider);
    final categories = ref.watch(categoriesProvider);
    final content = categories.when(
      skipLoadingOnReload: true,
      skipLoadingOnRefresh: true,
      loading: () => const GlassSkeleton(height: 78, rows: 5, columns: 2),
      error: (error, _) => GlassErrorState(
        error: error,
        message: context.tr(
          'Could not load categories. Check your connection.',
          'အမျိုးအစားများ မရယူနိုင်ပါ။ အင်တာနက်ကို စစ်ပါ။',
        ),
        onRetry: () => ref.invalidate(categoriesProvider),
      ),
      data: (snapshot) {
        final items = snapshot.value;
        if (items.isEmpty) {
          return _StepPanel(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                context.tr(
                  'No categories available right now.',
                  'ယခုအချိန်တွင် အမျိုးအစားများ မရှိပါ။',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(color: palette.authHint, fontSize: 13),
              ),
            ),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 470
                ? 3
                : constraints.maxWidth < 320
                ? 1
                : 2;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: items.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 78,
              ),
              itemBuilder: (context, index) {
                final category = items[index];
                return _CategoryCard(
                  category: category,
                  selected: wizard.category == category.slug,
                  onTap: () => ref
                      .read(publishWizardProvider.notifier)
                      .chooseCategory(category.slug),
                );
              },
            );
          },
        );
      },
    );
    final categoryError = publishErrorText(context, wizard.errors['category']);
    return _StepPage(
      gap: 18,
      header: PublishStepHeader(
        eyebrow: context.tr('Category', 'အမျိုးအစား'),
        title: context.tr('Choose a category', 'အမျိုးအစား ရွေးပါ'),
        subtitle: context.tr(
          'Pick the closest match for your listing.',
          'သင့်ကြော်ငြာနှင့် အနီးစပ်ဆုံး အမျိုးအစားကို ရွေးပါ။',
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          content,
          if (categoryError != null) ...[
            const SizedBox(height: 10),
            Text(
              categoryError,
              style: TextStyle(color: palette.authError, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final visual = categoryVisual(category.slug);
    final name = context.trTerm(category.name);
    final accent = palette.isDark
        ? Color.lerp(visual.color, Colors.white, 0.45)!
        : visual.color;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final myanmar = Localizations.localeOf(context).languageCode == 'my';
    final radius = BorderRadius.circular(18);
    final fill = selected
        ? [
            Color.lerp(
              palette.isDark ? const Color(0xff1d3050) : Colors.white,
              accent,
              palette.isDark ? 0.24 : 0.12,
            )!,
            Color.lerp(
              palette.isDark
                  ? const Color(0xff172742)
                  : const Color(0xffeff5ff),
              accent,
              palette.isDark ? 0.18 : 0.06,
            )!,
          ]
        : palette.isDark
        ? const [Color(0xeb243654), Color(0xd9162640)]
        : const [Color(0xf7ffffff), Color(0xdbf5f9ff)];
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: PressScale(
        onTap: onTap,
        child: AnimatedContainer(
          key: ValueKey('publish-category-${category.slug}'),
          duration: reduced ? Duration.zero : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: selected
                    ? accent.withValues(alpha: palette.isDark ? 0.30 : 0.22)
                    : palette.shadow,
                blurRadius: selected ? 18 : 10,
                offset: Offset(0, selected ? 8 : 4),
              ),
            ],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: selected ? accent : Colors.transparent,
              width: 1.6,
            ),
          ),
          child: Frost(
            radius: 18,
            blur: 18,
            rim: selected ? 0x00000000 : palette.authBorder.toARGB32(),
            colors: fill,
            shadow: false,
            highlight: true,
            child: SizedBox.expand(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 11),
                child: Row(
                  children: [
                    _CategoryIcon(
                      accent: accent,
                      icon: visual.icon,
                      selected: selected,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.ink,
                          fontSize: 12.8,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          height: myanmar ? 1.45 : 1.25,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryIcon extends StatelessWidget {
  const _CategoryIcon({
    required this.accent,
    required this.icon,
    required this.selected,
  });

  final Color accent;
  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 180),
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(13),
              gradient: selected
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color.lerp(accent, Colors.white, 0.16)!, accent],
                    )
                  : null,
              color: selected
                  ? null
                  : accent.withValues(alpha: palette.isDark ? 0.18 : 0.10),
              border: Border.all(
                color: selected
                    ? Colors.white.withValues(alpha: 0.28)
                    : accent.withValues(alpha: palette.isDark ? 0.28 : 0.16),
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: accent.withValues(
                          alpha: palette.isDark ? 0.34 : 0.26,
                        ),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              icon,
              size: 20,
              color: selected ? Colors.white : accent,
            ),
          ),
          if (selected)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent,
                  border: Border.all(
                    color: palette.isDark
                        ? const Color(0xff172742)
                        : Colors.white,
                    width: 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.32),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  LucideIcons.check,
                  size: 10,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class DetailsStep extends ConsumerWidget {
  const DetailsStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wizard = ref.watch(publishWizardProvider);
    final notifier = ref.read(publishWizardProvider.notifier);
    final slug = wizard.category;
    final schemaAsync = slug == null ? null : ref.watch(schemaProvider(slug));
    return _StepPage(
      header: PublishStepHeader(
        title: context.tr('Details', 'အသေးစိတ်'),
        subtitle: context.tr(
          'Tell buyers about your item.',
          'သင့်ပစ္စည်းအကြောင်း ဝယ်ယူသူများကို ပြောပြပါ။',
        ),
      ),
      child: _StepPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DraftGlassField(
              key: const ValueKey('publish-title'),
              label: context.tr('Title', 'ခေါင်းစဉ်'),
              initial: wizard.title,
              maxLength: 120,
              textCapitalization: TextCapitalization.sentences,
              errorText: publishErrorText(context, wizard.errors['title']),
              onChanged: notifier.setTitle,
            ),
            const SizedBox(height: 14),
            _DraftGlassField(
              key: const ValueKey('publish-description'),
              label: context.tr('Description', 'အသေးစိတ်'),
              initial: wizard.description,
              maxLength: 5000,
              minLines: 4,
              maxLines: 6,
              textCapitalization: TextCapitalization.sentences,
              errorText: publishErrorText(
                context,
                wizard.errors['description'],
              ),
              onChanged: notifier.setDescription,
            ),
            const SizedBox(height: 14),
            _GlassChoiceChips(
              label: context.tr('Price type', 'ဈေးနှုန်းပုံစံ'),
              choices: [
                (value: 'fixed', label: context.tr('Fixed', 'ဈေးသေ')),
                (
                  value: 'negotiable',
                  label: context.tr('Negotiable', 'ညှိနှိုင်းနိုင်'),
                ),
                (
                  value: 'contact_for_price',
                  label: context.tr('Contact for price', 'ဈေးမေးရန်'),
                ),
              ],
              selected: {wizard.priceType},
              errorText: publishErrorText(context, wizard.errors['price_type']),
              onTap: notifier.setPriceType,
              singleRow: true,
            ),
            if (schemaAsync != null) ...[
              const SizedBox(height: 16),
              schemaAsync.when(
                skipLoadingOnReload: true,
                skipLoadingOnRefresh: true,
                loading: () => const GlassSkeleton(height: 48, rows: 2),
                error: (error, _) => GlassErrorState(
                  error: error,
                  message: context.tr(
                    'Could not load this category. Check your connection.',
                    'ဤအမျိုးအစားကို မရယူနိုင်ပါ။ အင်တာနက်ကို စစ်ပါ။',
                  ),
                  onRetry: () => ref.invalidate(schemaProvider(slug!)),
                ),
                data: (snapshot) =>
                    _detailsForSchema(context, ref, snapshot.value, wizard),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _detailsForSchema(
    BuildContext context,
    WidgetRef ref,
    Fields schema,
    PublishWizardState wizard,
  ) {
    final notifier = ref.read(publishWizardProvider.notifier);
    final contactForPrice = wizard.priceType == 'contact_for_price';
    final priceLabel = schema['price_label'];
    final price = context.tr('Price', 'ဈေးနှုန်း');
    final label = priceLabel is String && priceLabel.isNotEmpty
        ? context.trTerm(priceLabel)
        : price;
    final priceRequired = schema['price_required'] != false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!contactForPrice) ...[
          _DraftGlassField(
            key: const ValueKey('publish-price'),
            label: '$label (${context.tr('MMK', 'ကျပ်')})',
            initial: wizard.price,
            maxLength: 12,
            keyboardType: TextInputType.number,
            errorText: publishErrorText(context, wizard.errors['price']),
            helperText: priceRequired
                ? null
                : context.tr(
                    'Optional for this category',
                    'ဤအမျိုးအစားအတွက် မဖြစ်မနေ မလိုပါ',
                  ),
            onChanged: notifier.setPrice,
          ),
          const SizedBox(height: 14),
        ],
        if (schema['has_condition'] == true)
          _GlassChoiceChips(
            label: context.tr('Condition', 'အခြေအနေ'),
            choices: [
              (value: 'new', label: context.tr('New', 'အသစ်')),
              (value: 'used', label: context.tr('Used', 'အဟောင်း')),
            ],
            selected: {?wizard.condition},
            errorText: publishErrorText(context, wizard.errors['condition']),
            onTap: notifier.setCondition,
          ),
      ],
    );
  }
}

class _GlassChoiceChips extends StatelessWidget {
  const _GlassChoiceChips({
    required this.label,
    required this.choices,
    required this.selected,
    required this.onTap,
    this.errorText,
    this.singleRow = false,
  });

  final String label;
  final List<_Choice> choices;
  final Set<String> selected;
  final ValueChanged<String> onTap;
  final String? errorText;
  final bool singleRow;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final myanmar = Localizations.localeOf(context).languageCode == 'my';
    final chips = [
      for (final choice in choices)
        _GlassChoiceChip(
          label: choice.label,
          selected: selected.contains(choice.value),
          onTap: () => onTap(choice.value),
          compact: singleRow,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: TextStyle(
            color: palette.ink,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            height: myanmar ? 1.8 : 1.4,
          ),
        ),
        const SizedBox(height: 8),
        if (singleRow)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < chips.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: chips[i]),
                ],
              ],
            ),
          )
        else
          Wrap(spacing: 8, runSpacing: 8, children: chips),
        if (errorText != null && errorText!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            errorText!,
            style: TextStyle(color: palette.authError, fontSize: 13),
          ),
        ],
      ],
    );
  }
}

class _GlassChoiceChip extends StatelessWidget {
  const _GlassChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final myanmar = Localizations.localeOf(context).languageCode == 'my';
    final unselectedFill = palette.isDark
        ? const [Color(0xcc243654), Color(0xaa17263f)]
        : const [Color(0xf2ffffff), Color(0xd9f2f7ff)];
    final rimColor = selected
        ? Colors.white.withValues(alpha: 0.34)
        : palette.authBorder;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: PressScale(
        onTap: onTap,
        child: Frost(
          radius: compact ? 18 : 999,
          blur: 16,
          rim: rimColor.toARGB32(),
          colors: selected
              ? [palette.authCtaStart, palette.authCtaEnd]
              : unselectedFill,
          shadowColor: palette.authCtaStart.withValues(alpha: 0.26),
          shadowBlur: selected && !compact ? 12 : 0,
          shadowOffset: const Offset(0, 4),
          shadow: selected && !compact,
          highlight: !selected,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: compact ? 46 : 42),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 6 : 14,
                vertical: compact ? 7 : 9,
              ),
              child: Center(
                widthFactor: compact ? null : 1,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (selected) ...[
                      Icon(
                        LucideIcons.check,
                        size: compact ? 12 : 14,
                        color: Colors.white,
                      ),
                      SizedBox(width: compact ? 3 : 5),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected ? Colors.white : palette.ink,
                          fontSize: compact ? 12.5 : 13.5,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          height: myanmar ? 1.45 : 1.25,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CategoryFieldsStep extends ConsumerWidget {
  const CategoryFieldsStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wizard = ref.watch(publishWizardProvider);
    final slug = wizard.category;
    final schemaAsync = slug == null ? null : ref.watch(schemaProvider(slug));
    final categories = ref.watch(categoriesProvider).value?.value ?? const [];
    String name = slug ?? '';
    for (final Category category in categories) {
      if (category.slug == slug) {
        name = context.trTerm(category.name);
        break;
      }
    }
    return _StepPage(
      header: PublishStepHeader(
        title: context
            .tr(':category details', ':category အသေးစိတ်')
            .replaceAll(':category', name),
        subtitle: context.tr(
          'Fill in the fields for this category.',
          'ဤအမျိုးအစားအတွက် အကွက်များကို ဖြည့်ပါ။',
        ),
      ),
      child: _StepPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (schemaAsync == null)
              const SizedBox.shrink()
            else
              schemaAsync.when(
                skipLoadingOnReload: true,
                skipLoadingOnRefresh: true,
                loading: () => const GlassSkeleton(height: 52, rows: 3),
                error: (error, _) => GlassErrorState(
                  error: error,
                  message: context.tr(
                    'Could not load this category. Check your connection.',
                    'ဤအမျိုးအစားကို မရယူနိုင်ပါ။ အင်တာနက်ကို စစ်ပါ။',
                  ),
                  onRetry: () => ref.invalidate(schemaProvider(slug!)),
                ),
                data: (snapshot) {
                  final attributes = categoryAttributes(snapshot.value);
                  if (attributes.isEmpty) {
                    return Text(
                      context.tr(
                        'This category has no extra fields.',
                        'ဤအမျိုးအစားတွင် ထပ်ဆောင်းအကွက် မရှိပါ။',
                      ),
                      style: TextStyle(
                        color: AppPalette.of(context).authHint,
                        fontSize: 13,
                      ),
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < attributes.length; i++) ...[
                        if (i > 0) const SizedBox(height: 14),
                        _AttributeField(attribute: attributes[i]),
                      ],
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _AttributeField extends ConsumerWidget {
  const _AttributeField({required this.attribute});
  final Fields attribute;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wizard = ref.watch(publishWizardProvider);
    final notifier = ref.read(publishWizardProvider.notifier);
    final key = attribute['key']?.toString() ?? '';
    final type = attribute['type']?.toString() ?? 'text';
    final value = wizard.attributes[key];
    final label =
        context.trTerm(attribute['name']?.toString() ?? key) +
        switch (attribute['unit']) {
          final String unit when unit.isNotEmpty =>
            ' (${context.trTerm(unit)})',
          _ => '',
        };
    final error = publishErrorText(context, wizard.errors['attr.$key']);
    final options = (attribute['options'] as List? ?? const [])
        .whereType<Fields>()
        .map(
          (option) => (
            value: option['value']?.toString() ?? '',
            label: context.trTerm(
              option['label']?.toString() ?? option['value']?.toString() ?? '',
            ),
          ),
        )
        .where((option) => option.value.isNotEmpty)
        .toList();
    if (type == 'boolean') {
      return _GlassChoiceChips(
        label: label,
        choices: [
          (value: '1', label: context.tr('Yes', 'ဟုတ်')),
          (value: '0', label: context.tr('No', 'မဟုတ်')),
        ],
        selected: value is bool ? {value ? '1' : '0'} : const {},
        errorText: error,
        onTap: (choice) => notifier.setAttribute(key, choice == '1'),
      );
    }
    if ((type == 'select' || type == 'multi_select') && options.isNotEmpty) {
      final multi = type == 'multi_select';
      final selected = value == null
          ? const <String>{}
          : value is List
          ? value.map((item) => item.toString()).toSet()
          : {value.toString()};
      return _GlassChoiceChips(
        label: label,
        choices: options,
        selected: selected,
        errorText: error,
        onTap: (choice) {
          if (!multi) {
            notifier.setAttribute(key, choice);
            return;
          }
          final next = {...selected};
          if (!next.remove(choice)) next.add(choice);
          notifier.setAttribute(key, [
            for (final option in options)
              if (next.contains(option.value)) option.value,
          ]);
        },
      );
    }
    final numeric = type == 'number' || type == 'decimal' || type == 'year';
    return _DraftGlassField(
      key: ValueKey('attr-$key-${wizard.category}'),
      label: label,
      initial: value?.toString() ?? '',
      keyboardType: !numeric
          ? null
          : type == 'year'
          ? TextInputType.number
          : TextInputType.numberWithOptions(decimal: true),
      maxLength: type == 'text'
          ? 255
          : type == 'year'
          ? 4
          : 20,
      errorText: error,
      onChanged: (text) => notifier.setAttribute(key, text),
    );
  }
}

class LocationStep extends ConsumerWidget {
  const LocationStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wizard = ref.watch(publishWizardProvider);
    final notifier = ref.read(publishWizardProvider.notifier);
    final regions = ref.watch(regionsTreeProvider);
    return _StepPage(
      header: PublishStepHeader(
        title: context.tr('Location', 'တည်နေရာ'),
        subtitle: context.tr(
          'Where is your item located?',
          'သင့်ပစ္စည်း ဘယ်နေရာမှာ ရှိပါသလဲ။',
        ),
      ),
      child: _StepPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DraftGlassField(
              key: const ValueKey('publish-address'),
              label: context.tr('Address (optional)', 'လိပ်စာ (မထည့်လည်းရ)'),
              initial: wizard.address,
              maxLength: 255,
              leadingIcon: LucideIcons.mapPin,
              textCapitalization: TextCapitalization.sentences,
              errorText: publishErrorText(context, wizard.errors['address']),
              onChanged: notifier.setAddress,
            ),
            const SizedBox(height: 14),
            _DraftGlassField(
              key: const ValueKey('publish-phone'),
              label: context.tr(
                'Contact phone (optional)',
                'ဆက်သွယ်ရန် ဖုန်း (မထည့်လည်းရ)',
              ),
              initial: wizard.contactPhone,
              maxLength: 22,
              leadingIcon: LucideIcons.phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              helperText: context.tr(
                'Clear to omit the phone number from this post.',
                'ဤကြော်ငြာတွင် ဖုန်းနံပါတ် မထည့်လိုပါက ဖျက်ထားပါ။',
                '清空后此帖子不显示电话。',
              ),
              errorText: publishErrorText(
                context,
                wizard.errors['contact_phone'],
              ),
              onChanged: notifier.setContactPhone,
            ),
            const SizedBox(height: 16),
            regions.when(
              skipLoadingOnReload: true,
              skipLoadingOnRefresh: true,
              loading: () => const GlassSkeleton(height: 48, rows: 3),
              error: (error, _) => GlassErrorState(
                error: error,
                message: context.tr(
                  'Could not load locations. Check your connection.',
                  'တည်နေရာများ မရယူနိုင်ပါ။ အင်တာနက်ကို စစ်ပါ။',
                ),
                onRetry: () => ref.invalidate(regionsTreeProvider),
              ),
              data: (tree) => _LocationSelectors(tree: tree, wizard: wizard),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationSelectors extends ConsumerWidget {
  const _LocationSelectors({required this.tree, required this.wizard});
  final List<RegionNode> tree;
  final PublishWizardState wizard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(publishWizardProvider.notifier);
    RegionNode? selectedRegion;
    for (final region in tree) {
      if (region.id == wizard.regionId) {
        selectedRegion = region;
        break;
      }
    }
    final districts = selectedRegion?.districts ?? const <DistrictNode>[];
    DistrictNode? selectedDistrict;
    for (final district in districts) {
      if (district.id == wizard.districtId) {
        selectedDistrict = district;
        break;
      }
    }
    final townships = selectedDistrict?.townships ?? const <TownshipNode>[];
    final townshipExists = townships.any((t) => t.slug == wizard.township);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassSelectField<int>(
          label: context.tr('Region', 'တိုင်းဒေသကြီး / ပြည်နယ်'),
          value: selectedRegion?.id ?? -1,
          choices: {
            -1: context.tr('Choose…', 'ရွေးပါ…'),
            for (final region in tree) region.id: region.name,
          },
          onChanged: (value) {
            if (value == null) return;
            notifier.setRegion(value == -1 ? null : value);
          },
          topMargin: 0,
        ),
        GlassSelectField<int>(
          label: context.tr('District', 'ခရိုင်'),
          value: selectedDistrict?.id ?? -1,
          choices: {
            -1: context.tr('Choose…', 'ရွေးပါ…'),
            for (final district in districts) district.id: district.name,
          },
          enabled: selectedRegion != null,
          onChanged: selectedRegion == null
              ? null
              : (value) {
                  if (value == null) return;
                  notifier.setDistrict(value == -1 ? null : value);
                },
          topMargin: 10,
        ),
        GlassSelectField<String>(
          label: context.tr('Township', 'မြို့နယ်'),
          value: townshipExists ? wizard.township! : '',
          choices: {
            '': context.tr('Choose…', 'ရွေးပါ…'),
            for (final township in townships) township.slug: township.name,
          },
          enabled: selectedDistrict != null,
          errorText: publishErrorText(context, wizard.errors['township']),
          onChanged: selectedDistrict == null
              ? null
              : (value) => notifier.setTownship(
                  value == null || value.isEmpty ? null : value,
                ),
          topMargin: 10,
        ),
      ],
    );
  }
}

class PhotosStep extends ConsumerWidget {
  const PhotosStep({super.key});

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    int max,
    int maxBytes,
  ) async {
    try {
      final source = await choosePhotoSource(context);
      if (source == null || !context.mounted) return;
      await ref.read(photosProvider.notifier).pick(max, maxBytes, source);
      if (!context.mounted) return;
      ref.read(publishWizardProvider.notifier).clearError('photos');
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final wizard = ref.watch(publishWizardProvider);
    final images = ref.watch(photosProvider);
    final limits = ref.watch(limitsProvider).value;
    final max = (limits?['max_listing_images'] as num?)?.toInt() ?? 10;
    final maxKb = (limits?['max_image_size_kb'] as num?)?.toInt() ?? 10240;
    final maxBytes = maxKb * 1024;
    final required = categoryRequiresPhotos(wizard.category);
    final help = required
        ? context
              .tr(
                'Add up to :max photos. The first is the cover.',
                'ဓာတ်ပုံ :max ပုံအထိ ထည့်ပါ။ ပထမပုံသည် မျက်နှာဖုံးဖြစ်သည်။',
              )
              .replaceAll(':max', '$max')
        : context
              .tr(
                'Photos are optional (up to :max).',
                'ဓာတ်ပုံများသည် မဖြစ်မနေ မလိုပါ (:max ပုံအထိ)။',
              )
              .replaceAll(':max', '$max');
    final photoError = publishErrorText(context, wizard.errors['photos']);
    final notifier = ref.read(photosProvider.notifier);
    final cover = images.isEmpty ? null : images.first;
    final remainingSlots = max > 1 ? max - 1 : 0;
    return _StepPage(
      header: PublishStepHeader(
        title: context.tr('Photos', 'ဓာတ်ပုံများ'),
        subtitle: help,
        trailing: GlassChip(
          label: '${images.length}/$max',
          variant: images.isEmpty && required
              ? GlassChipVariant.neutral
              : GlassChipVariant.brand,
        ),
      ),
      child: _StepPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (photoError != null) ...[
              GlassBanner(message: photoError, tone: GlassBannerTone.error),
              const SizedBox(height: 12),
            ],
            _CoverPhotoSlot(
              file: cover,
              onPick: () => _pick(context, ref, max, maxBytes),
              onRemove: cover == null ? null : () => notifier.remove(0),
            ),
            if (remainingSlots > 0) ...[
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: remainingSlots,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                ),
                itemBuilder: (context, slot) {
                  final index = slot + 1;
                  if (index >= images.length) {
                    return _AddPhotoSlot(
                      key: ValueKey('publish-photo-slot-$index'),
                      onTap: () => _pick(context, ref, max, maxBytes),
                    );
                  }
                  final file = images[index];
                  return KeyedSubtree(
                    key: ValueKey('publish-photo-slot-$index'),
                    child: _PhotoTile(
                      key: ObjectKey(file),
                      file: file,
                      index: index,
                      count: images.length,
                      onRemove: () => notifier.remove(index),
                      onMoveEarlier: () => notifier.move(index, index - 1),
                      onMoveLater: index == images.length - 1
                          ? null
                          : () => notifier.move(index, index + 1),
                      onSetCover: () => notifier.cover(index),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      LucideIcons.info,
                      size: 14,
                      color: palette.authHint,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      context.tr(
                        'The first photo is the cover. Use the arrows to reorder or the star to set a cover.',
                        'ပထမဓာတ်ပုံသည် မျက်နှာဖုံးဖြစ်သည်။ အစီအစဉ်ပြောင်းရန် မြှားများကို သုံးပါ၊ မျက်နှာဖုံးရွေးရန် ကြယ်ကို နှိပ်ပါ။',
                      ),
                      style: TextStyle(
                        color: palette.authHint,
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CoverPhotoSlot extends StatelessWidget {
  const _CoverPhotoSlot({
    required this.file,
    required this.onPick,
    required this.onRemove,
  });

  final XFile? file;
  final VoidCallback onPick;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return SizedBox(
      key: const ValueKey('publish-cover-slot'),
      height: 168,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (file == null)
            _EmptyPhotos(onTap: onPick)
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _PhotoPreview(key: ObjectKey(file!), file!),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 70,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              const Color(0x00000000),
                              Colors.black.withValues(alpha: 0.55),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: palette.isDark
                          ? const Color(0x40ffffff)
                          : const Color(0xd9ffffff),
                      width: 1.4,
                    ),
                  ),
                ),
              ),
            ),
            if (onRemove != null)
              Positioned(
                right: 8,
                bottom: 8,
                child: _CircleGlassButton(
                  icon: LucideIcons.x,
                  semanticLabel: context.tr('Delete photo', 'ဓာတ်ပုံ ဖျက်မည်'),
                  onTap: onRemove,
                  size: 28,
                ),
              ),
          ],
          const Positioned(left: 8, top: 8, child: _CoverBadge()),
        ],
      ),
    );
  }
}

class _CoverBadge extends StatelessWidget {
  const _CoverBadge();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final myanmar = Localizations.localeOf(context).languageCode == 'my';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: LinearGradient(
          colors: [palette.authCtaStart, palette.authCtaEnd],
        ),
        border: Border.all(color: const Color(0x55ffffff)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x331761e7),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        context.tr('Cover', 'မျက်နှာဖုံး'),
        style: TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          height: myanmar ? 1.5 : 1.2,
        ),
      ),
    );
  }
}

class _EmptyPhotos extends StatelessWidget {
  const _EmptyPhotos({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final label = context.tr('Add photos', 'ဓာတ်ပုံ ထည့်မည်');
    final myanmar = Localizations.localeOf(context).languageCode == 'my';
    return Semantics(
      button: true,
      label: label,
      child: PressScale(
        onTap: onTap,
        child: Frost(
          radius: 22,
          blur: 18,
          rim: palette.authBorder.toARGB32(),
          colors: palette.isDark
              ? const [Color(0xcc243654), Color(0xaa17263f)]
              : const [Color(0xe6ffffff), Color(0xc7eef5ff)],
          shadow: false,
          highlight: true,
          child: SizedBox.expand(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.brand.withValues(
                      alpha: palette.isDark ? 0.20 : 0.10,
                    ),
                    border: Border.all(
                      color: palette.brand.withValues(alpha: 0.22),
                    ),
                  ),
                  child: Icon(
                    LucideIcons.image,
                    size: 22,
                    color: palette.brand,
                  ),
                ),
                const SizedBox(height: 11),
                Text(
                  label,
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    height: myanmar ? 1.6 : 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(
                    'Choose from camera or gallery',
                    'ကင်မရာ သို့မဟုတ် ဓာတ်ပုံများထဲမှ ရွေးပါ',
                  ),
                  style: TextStyle(
                    color: palette.authHint,
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    super.key,
    required this.file,
    required this.index,
    required this.count,
    required this.onRemove,
    required this.onSetCover,
    this.onMoveEarlier,
    this.onMoveLater,
  });

  final XFile file;
  final int index;
  final int count;
  final VoidCallback onRemove;
  final VoidCallback onSetCover;
  final VoidCallback? onMoveEarlier;
  final VoidCallback? onMoveLater;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _PhotoPreview(key: ObjectKey(file), file),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 46,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0x00000000),
                          Colors.black.withValues(alpha: 0.55),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: palette.isDark
                      ? const Color(0x40ffffff)
                      : const Color(0xd9ffffff),
                  width: 1.4,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 6,
          top: 6,
          child: _CircleGlassButton(
            icon: LucideIcons.star,
            semanticLabel: context.tr(
              'Set as cover',
              'မျက်နှာဖုံးအဖြစ် ရွေးမည်',
            ),
            onTap: onSetCover,
            size: 24,
          ),
        ),
        Positioned(
          left: 5,
          right: 5,
          bottom: 5,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (count > 1)
                _CircleGlassButton(
                  icon: LucideIcons.chevronLeft,
                  semanticLabel: context.tr(
                    'Move photo earlier',
                    'ဓာတ်ပုံကို ရှေ့သို့ ရွှေ့မည်',
                  ),
                  onTap: onMoveEarlier,
                  size: 24,
                )
              else
                const SizedBox.shrink(),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (count > 1) ...[
                    _CircleGlassButton(
                      icon: LucideIcons.chevronRight,
                      semanticLabel: context.tr(
                        'Move photo later',
                        'ဓာတ်ပုံကို နောက်သို့ ရွှေ့မည်',
                      ),
                      onTap: onMoveLater,
                      size: 24,
                    ),
                    const SizedBox(width: 2),
                  ],
                  _CircleGlassButton(
                    icon: LucideIcons.x,
                    semanticLabel: context.tr(
                      'Delete photo',
                      'ဓာတ်ပုံ ဖျက်မည်',
                    ),
                    onTap: onRemove,
                    size: 24,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PhotoPreview extends StatefulWidget {
  const _PhotoPreview(this.file, {super.key});
  final XFile file;

  @override
  State<_PhotoPreview> createState() => _PhotoPreviewState();
}

class _PhotoPreviewState extends State<_PhotoPreview> {
  late final Future<Uint8List> _bytes = widget.file.readAsBytes();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return Image.memory(
            snapshot.data!,
            fit: BoxFit.cover,
            cacheWidth: 360,
            gaplessPlayback: true,
          );
        }
        return ColoredBox(
          color: palette.isDark
              ? const Color(0xff18253a)
              : const Color(0xffe7eefb),
          child: Icon(
            snapshot.hasError ? LucideIcons.imageOff : LucideIcons.image,
            size: 26,
            color: palette.muted,
          ),
        );
      },
    );
  }
}

class _AddPhotoSlot extends StatelessWidget {
  const _AddPhotoSlot({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final label = context.tr('Add photos', 'ဓာတ်ပုံ ထည့်မည်');
    return Semantics(
      button: true,
      label: label,
      child: PressScale(
        onTap: onTap,
        child: Frost(
          radius: 18,
          blur: 14,
          rim: palette.authBorder.toARGB32(),
          colors: palette.isDark
              ? const [Color(0xcc243654), Color(0xaa17263f)]
              : const [Color(0xe6ffffff), Color(0xc7eef5ff)],
          shadow: false,
          highlight: true,
          child: SizedBox.expand(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: palette.brand.withValues(alpha: 0.18),
                  width: 1.2,
                ),
              ),
              child: Center(
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.brand.withValues(alpha: 0.12),
                    border: Border.all(
                      color: palette.brand.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Icon(LucideIcons.plus, size: 19, color: palette.brand),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleGlassButton extends StatelessWidget {
  const _CircleGlassButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.size = 30,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tooltip(
      message: semanticLabel,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: semanticLabel,
        child: PressScale(
          enabled: enabled,
          onTap: onTap,
          child: Opacity(
            opacity: enabled ? 1 : 0.32,
            child: SizedBox.square(
              dimension: size,
              child: Frost(
                radius: 999,
                blur: 12,
                rim: 0x55ffffff,
                colors: const [Color(0x990d1830), Color(0x660d1830)],
                shadow: false,
                highlight: true,
                child: Center(
                  child: Icon(icon, size: size * 0.58, color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DraftGlassField extends StatefulWidget {
  const _DraftGlassField({
    super.key,
    required this.label,
    required this.initial,
    required this.onChanged,
    this.errorText,
    this.helperText,
    this.maxLength,
    this.maxLines = 1,
    this.minLines,
    this.keyboardType,
    this.inputFormatters,
    this.leadingIcon,
    this.textCapitalization = TextCapitalization.none,
  });

  final String label;
  final String initial;
  final ValueChanged<String> onChanged;
  final String? errorText;
  final String? helperText;
  final int? maxLength;
  final int maxLines;
  final int? minLines;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final IconData? leadingIcon;
  final TextCapitalization textCapitalization;

  @override
  State<_DraftGlassField> createState() => _DraftGlassFieldState();
}

class _DraftGlassFieldState extends State<_DraftGlassField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void didUpdateWidget(covariant _DraftGlassField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initial != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.initial,
        selection: TextSelection.collapsed(offset: widget.initial.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassField(
    label: widget.label,
    controller: _controller,
    leadingIcon: widget.leadingIcon,
    keyboardType: widget.keyboardType,
    inputFormatters: widget.inputFormatters,
    maxLength: widget.maxLength,
    maxLines: widget.maxLines,
    minLines: widget.minLines,
    textCapitalization: widget.textCapitalization,
    errorText: widget.errorText,
    helperText: widget.helperText,
    onChanged: widget.onChanged,
    topMargin: 0,
  );
}
