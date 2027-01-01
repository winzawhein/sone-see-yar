import 'package:sone_see_yar/shared/widgets/thumbnail_size.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/image_picker_service.dart';
import '../../../../core/services/taps.dart';
import '../../../../core/validators/phone.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_chip.dart';
import '../../../../shared/widgets/glass/glass_dialog.dart';
import '../../../../shared/widgets/glass/glass_field.dart';
import '../../../../shared/widgets/glass/glass_list_row.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_sheet.dart';
import '../../../../shared/widgets/glass/glass_states.dart';
import '../../../../shared/widgets/glass/glass_toast.dart';
import '../../../auth/application/controllers/current_user_controller.dart';
import '../../../auth/application/providers/auth_providers.dart';
import '../../../auth/data/models/region_tree_dto.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../../auth/presentation/widgets/phone_field.dart';
import '../../../profile/presentation/utils/profile_copy.dart';
import '../../../profile/presentation/widgets/profile_shell.dart';
import '../../application/controllers/shop_controller.dart';
import '../../domain/entities/shop.dart';

class ShopSettingsPage extends ConsumerStatefulWidget {
  const ShopSettingsPage({super.key, this.upgrade = false});
  final bool upgrade;

  @override
  ConsumerState<ShopSettingsPage> createState() => _ShopSettingsPageState();
}

class _ShopSettingsPageState extends ConsumerState<ShopSettingsPage> {
  final _name = TextEditingController();
  final _slug = TextEditingController();
  final _descriptionMy = TextEditingController();
  final _descriptionEn = TextEditingController();
  final _address = TextEditingController();
  final _openingHours = TextEditingController();
  final _facebook = TextEditingController();
  final List<TextEditingController> _phones = [];
  bool _seeded = false;
  bool _requestedUser = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(shopMutationProvider.notifier).clearFeedback();
      if (ref.read(currentUserProvider).value == null && !_requestedUser) {
        _requestedUser = true;
        ref.read(currentUserProvider.notifier).refresh();
      }
    });
  }

  @override
  void dispose() {
    for (final controller in _phones) {
      controller.dispose();
    }
    _name.dispose();
    _slug.dispose();
    _descriptionMy.dispose();
    _descriptionEn.dispose();
    _address.dispose();
    _openingHours.dispose();
    _facebook.dispose();
    super.dispose();
  }

  void _syncControllers(ShopFormState form) {
    _name.text = form.name;
    _slug.text = form.slug;
    _descriptionMy.text = form.descriptionMy;
    _descriptionEn.text = form.descriptionEn;
    _address.text = form.address;
    _openingHours.text = form.openingHours;
    _facebook.text = form.facebookUrl;
    for (final controller in _phones) {
      controller.dispose();
    }
    _phones
      ..clear()
      ..addAll([
        for (final phone in form.phones)
          TextEditingController(text: extractMyanmarPhoneDigits(phone)),
      ]);
    if (_phones.isEmpty) _phones.add(TextEditingController());
  }

  void _seed(CurrentUser user, Shop? shop) {
    final formController = ref.read(shopFormProvider.notifier);
    if (!user.isBusiness && widget.upgrade) {
      formController.seedForUpgrade(user);
    } else {
      formController.seedFromShop(shop, upgrade: widget.upgrade);
    }
    _seeded = true;
    _syncControllers(ref.read(shopFormProvider));
    if (user.isBusiness && !ref.read(shopControllerProvider).hasError) {
      final public = shop?.isPublic == true;
      showGlassToast(
        context,
        shop == null
            ? context.tr(
                'Create your shop first.',
                'သင့်ဆိုင်ကို ဦးစွာ ဖန်တီးပါ။',
              )
            : public
            ? context.tr(
                'Your shop is public.',
                'သင်၏ဆိုင်ကို အများမြင်နိုင်ပါသည်။',
              )
            : context.tr(
                'Your shop is not public yet. Publish your profile to show it.',
                'သင်၏ဆိုင်ကို အများမမြင်နိုင်သေးပါ။ ပရိုဖိုင်ကို ထုတ်ဝေပါ။',
              ),
        tone: public ? GlassBannerTone.success : GlassBannerTone.info,
      );
    }
  }

  Future<void> _pickImage({required bool cover}) async {
    final source = await showGlassBottomSheet<ImageSource>(
      context: context,
      title: context.tr(
        cover ? 'Choose cover photo' : 'Choose logo',
        cover ? 'မျက်နှာဖုံးပုံ ရွေးပါ' : 'လိုဂို ရွေးပါ',
      ),
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GlassListRow(
            title: context.tr('Camera', 'ကင်မရာ'),
            leading: const GlassIconTile(icon: LucideIcons.camera),
            showDivider: true,
            onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
          ),
          GlassListRow(
            title: context.tr('Gallery', 'ပြခန်း'),
            leading: const GlassIconTile(icon: LucideIcons.image),
            onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
          ),
        ],
      ),
    );
    if (source == null || !mounted) return;
    try {
      final picked = await ref
          .read(imagePickerServiceProvider)
          .pickImage(
            source: source,
            maxWidth: cover ? 1600 : 1200,
            maxHeight: cover ? 1600 : 1200,
            imageQuality: 85,
          );
      if (picked == null || !mounted) return;
      final controller = ref.read(shopControllerProvider.notifier);
      final ok = cover
          ? await controller.uploadCover(picked)
          : await controller.uploadLogo(picked);
      if (!ok && mounted) {
        final errors = ref.read(shopMutationProvider).fieldErrors;
        if (errors.isNotEmpty) {
          ref.read(shopFormProvider.notifier).setFieldErrors(errors);
        }
      }
    } on ImagePickException catch (error) {
      if (!mounted) return;
      ref.read(shopFormProvider.notifier).setFieldErrors({
        'image': [error.code],
      });
    } catch (_) {
      if (!mounted) return;
      ref.read(shopFormProvider.notifier).setFieldErrors({
        'image': ['picker_failed'],
      });
    }
  }

  Future<bool> _confirmUpgrade(ShopInput input) async {
    return showGlassDialog(
      context: context,
      title: context.tr(
        'Upgrade to business?',
        'လုပ်ငန်းအကောင့်သို့ အဆင့်မြှင့်မည်လား။',
      ),
      message: context.tr(
        'Upgrading adds a shop profile. A business account cannot be changed back to an individual account.',
        'အဆင့်မြှင့်ခြင်းသည် ဆိုင်ပရိုဖိုင် ထည့်ပေးပါမည်။ လုပ်ငန်းအကောင့်ကို တစ်ဦးချင်းအကောင့်သို့ ပြန်ပြောင်း၍ မရပါ။',
      ),
      confirmLabel: context.tr('Upgrade to business', 'အဆင့်မြှင့်ရန်'),
    );
  }

  Future<void> _save({required bool upgrade}) async {
    final formController = ref.read(shopFormProvider.notifier);
    final errors = formController.validate(upgrade: upgrade);
    if (errors.isNotEmpty) return;
    final input = formController.toInput();
    if (upgrade) {
      final confirmed = await _confirmUpgrade(input);
      if (!confirmed || !mounted) return;
    }
    final outcome = await ref
        .read(shopControllerProvider.notifier)
        .saveShop(input, upgrade: upgrade);
    if (!mounted) return;
    if (outcome.success) {
      formController.markSaved();
      if (outcome.upgraded) {
        context.replace('/profile/shop');
      }
    } else if (outcome.fieldErrors.isNotEmpty) {
      formController.setFieldErrors(outcome.fieldErrors);
    }
  }

  Future<bool> _confirmDiscard() async {
    final form = ref.read(shopFormProvider);
    if (!form.dirty) return true;
    return showGlassDialog(
      context: context,
      title: context.tr('Discard changes?', 'ပြောင်းလဲမှုများ ပယ်ဖျက်မည်လာ?'),
      message: context.tr(
        'You have unsaved shop changes.',
        'မသိမ်းရသေးသော ဆိုင်ပြောင်းလဲမှုများ ရှိပါသည်။',
      ),
      confirmLabel: context.tr('Discard', 'ပယ်ဖျက်'),
      cancelLabel: context.tr('Keep editing', 'ဆက်ပြင်ရန်'),
      destructive: true,
    );
  }

  String? _fieldError(Map<String, List<String>> errors, String key) =>
      errors[key]?.first;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final user = ref.watch(currentUserProvider).value;
    final shopAsync = ref.watch(shopControllerProvider);
    final form = ref.watch(shopFormProvider);
    final mutation = ref.watch(shopMutationProvider);
    final regions = ref.watch(regionsTreeProvider);
    final shop = shopAsync.value;

    ref.listen<ShopMutationState>(shopMutationProvider, (previous, next) {
      if (!mounted) return;
      final notice = next.upgradeNotice;
      if (notice != null && notice != previous?.upgradeNotice) {
        showGlassToast(context, notice, tone: GlassBannerTone.warning);
        return;
      }
      final failure = next.failure;
      if (failure != null &&
          failure != previous?.failure &&
          next.fieldErrors.isEmpty) {
        showGlassToast(
          context,
          profileFailureMessage(context, failure),
          tone: GlassBannerTone.error,
        );
        return;
      }
      final message = next.message;
      if (message != null &&
          message != previous?.message &&
          next.failure == null &&
          next.upgradeNotice == null) {
        showGlassToast(context, message, tone: GlassBannerTone.success);
      }
    });

    final isUpgradeMode = user != null && !user.isBusiness && widget.upgrade;
    final needsUpgrade = user != null && !user.isBusiness && !widget.upgrade;
    final waitingShop = user != null && user.isBusiness && shopAsync.isLoading;

    if (user != null && !_seeded && !waitingShop && !needsUpgrade) {
      if (isUpgradeMode || user.isBusiness) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_seeded) _seed(user, shop);
        });
      }
    }

    final title = isUpgradeMode
        ? context.tr(
            'Upgrade to business',
            'လုပ်ငန်းအကောင့်သို့ အဆင့်မြှင့်ရန်',
          )
        : context.tr('Shop settings', 'ဆိုင် ဆက်တင်များ');

    Widget body;
    if (user == null && ref.watch(currentUserProvider).isLoading) {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
        children: const [GlassLoading(cards: 3, cardHeight: 140)],
      );
    } else if (needsUpgrade) {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 130),
        children: [
          GlassPanel(
            radius: 24,
            blur: 22,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(LucideIcons.store, size: 32, color: palette.brand),
                const SizedBox(height: 12),
                Text(
                  context.tr(
                    'A business account is required.',
                    'လုပ်ငန်းအကောင့် လိုအပ်ပါသည်။',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr(
                    'Upgrade your individual account to create a shop profile.',
                    'ဆိုင်ပရိုဖိုင် ဖန်တီးရန် သင့်တစ်ဦးချင်းအကောင့်ကို အဆင့်မြှင့်ပါ။',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                GlassPrimaryButton(
                  label: context.tr(
                    'Upgrade to business',
                    'လုပ်ငန်းအကောင့်သို့ အဆင့်မြှင့်ရန်',
                  ),
                  auth: false,
                  onPressed: () => context.replace('/profile/shop?upgrade=1'),
                ),
                const SizedBox(height: 8),
                GlassSecondaryButton(
                  label: context.tr('Go to profile', 'ပရိုဖိုင်သို့ သွားရန်'),
                  onPressed: () => context.go('/profile'),
                ),
              ],
            ),
          ),
        ],
      );
    } else if (user == null && ref.watch(currentUserProvider).hasError) {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 130),
        children: [
          GlassErrorState(
            error: ref.watch(currentUserProvider).error,
            message: context.tr(
              'Could not load your account.',
              'သင့်အကောင့်ကို မရယူနိုင်ပါ။',
            ),
            onRetry: () => ref.read(currentUserProvider.notifier).refresh(),
          ),
        ],
      );
    } else if (user == null || waitingShop) {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
        children: const [GlassLoading(cards: 3, cardHeight: 140)],
      );
    } else if (user.isBusiness && shopAsync.hasError) {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 130),
        children: [
          GlassErrorState(
            error: shopAsync.error,
            message: context.tr(
              'Could not load your shop. Check your connection.',
              'သင့်ဆိုင်ကို မရယူနိုင်ပါ။ အင်တာနက်စစ်ပါ။',
            ),
            onRetry: () => ref.read(shopControllerProvider.notifier).refresh(),
          ),
        ],
      );
    } else {
      final saving = mutation.isPending('save');
      final uploadingLogo = mutation.isPending('logo');
      final uploadingCover = mutation.isPending('cover');
      final currentShop = user.isBusiness ? shop : null;
      final errors = form.fieldErrors;
      final public = currentShop?.isPublic == true;
      final showUploads = user.isBusiness && currentShop != null;
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
        children: [
          if (isUpgradeMode)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassBanner(
                tone: GlassBannerTone.warning,
                message: context.tr(
                  'Upgrading adds a shop profile. A business account cannot be changed back to an individual account.',
                  'အဆင့်မြှင့်ခြင်းသည် ဆိုင်ပရိုဖိုင် ထည့်ပေးပါမည်။ လုပ်ငန်းအကောင့်ကို တစ်ဦးချင်းအကောင့်သို့ ပြန်ပြောင်း၍ မရပါ။',
                ),
              ),
            ),
          if (public && currentShop != null)
            Align(
              alignment: Alignment.centerRight,
              child: GlassTextButton(
                label: context.tr('View shop', 'ဆိုင်ကြည့်ရန်'),
                onPressed: () => context.push('/shops/${currentShop.slug}'),
              ),
            ),
          if (showUploads) ...[
            GlassPanel(
              radius: 22,
              blur: 20,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CoverPreview(
                    shop: currentShop,
                    uploading: uploadingCover,
                    onPick: () => _pickImage(cover: true),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _LogoPreview(
                        shop: currentShop,
                        uploading: uploadingLogo,
                        onPick: () => _pickImage(cover: false),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('Logo', 'လိုဂို'),
                              style: TextStyle(
                                color: palette.ink,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            GlassSecondaryButton(
                              label: currentShop.logo == null
                                  ? context.tr('Upload logo', 'လိုဂို တင်ရန်')
                                  : context.tr(
                                      'Change logo',
                                      'လိုဂို ပြောင်းရန်',
                                    ),
                              minHeight: 42,
                              loading: uploadingLogo,
                              onPressed: uploadingLogo
                                  ? null
                                  : () => _pickImage(cover: false),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (errors['image'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        profileErrorText(context, errors['image']!.first),
                        style: TextStyle(
                          color: palette.authError,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          GlassPanel(
            radius: 24,
            blur: 22,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GlassField(
                  label: context.tr('Shop name', 'ဆိုင်အမည်'),
                  controller: _name,
                  hintText: 'Aung Car Sale',
                  leadingIcon: LucideIcons.store,
                  maxLength: 100,
                  enabled: !saving,
                  onChanged: (v) =>
                      ref.read(shopFormProvider.notifier).setName(v),
                  errorText: _fieldError(errors, 'name'),
                ),
                GlassField(
                  label: context.tr(
                    'Web address (optional)',
                    'ဝက်ဘ်လိပ်စာ (ရွေးချယ်နိုင်)',
                  ),
                  controller: _slug,
                  hintText: 'aung-car-sale',
                  leadingIcon: LucideIcons.link,
                  maxLength: 60,
                  enabled: !saving,
                  helperText: context.tr(
                    'Leave empty to generate from your shop name.',
                    'ဆိုင်အမည်မှ အလိုအလျောက် ဖန်တီးရန် လွတ်ထားပါ။',
                  ),
                  onChanged: (v) =>
                      ref.read(shopFormProvider.notifier).setSlug(v),
                  errorText: _fieldError(errors, 'slug'),
                ),
                GlassField(
                  label: context.tr(
                    'About the business (Myanmar)',
                    'လုပ်ငန်းအကြောင်း (မြန်မာ)',
                  ),
                  controller: _descriptionMy,
                  maxLines: 4,
                  minLines: 3,
                  maxLength: 2000,
                  enabled: !saving,
                  onChanged: (v) =>
                      ref.read(shopFormProvider.notifier).setDescriptionMy(v),
                  errorText: _fieldError(errors, 'description.my'),
                ),
                GlassField(
                  label: context.tr(
                    'About the business (English)',
                    'လုပ်ငန်းအကြောင်း (English)',
                  ),
                  controller: _descriptionEn,
                  maxLines: 4,
                  minLines: 3,
                  maxLength: 2000,
                  enabled: !saving,
                  onChanged: (v) =>
                      ref.read(shopFormProvider.notifier).setDescriptionEn(v),
                  errorText: _fieldError(errors, 'description.en'),
                ),
                const SizedBox(height: 12),
                Text(
                  context.tr('Phone numbers', 'ဖုန်းနံပါတ်များ'),
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                for (var i = 0; i < _phones.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: PhoneField(
                            label: i == 0
                                ? context.tr('Phone numbers', 'ဖုန်းနံပါတ်များ')
                                : '${context.tr('Phone numbers', 'ဖုန်းနံပါတ်များ')} ${i + 1}',
                            controller: _phones[i],
                            enabled: !saving,
                            topMargin: 4,
                            errorText: _fieldError(errors, 'phones.$i'),
                            helperText: i == 0
                                ? context.tr(
                                    'Shown on your shop page depending on the Call button setting.',
                                    'ခေါ်ဆိုမှုခလုတ် ဆက်တင်ပေါ်မူတည်၍ သင့်ဆိုင်စာမျက်နှာတွင် ပြပါမည်။',
                                  )
                                : null,
                            onChanged: (v) => ref
                                .read(shopFormProvider.notifier)
                                .setPhone(i, v),
                          ),
                        ),
                        if (_phones.length > 1)
                          Padding(
                            padding: const EdgeInsets.only(left: 6, top: 30),
                            child: IconButton(
                              tooltip: context.tr(
                                'Remove phone',
                                'ဖုန်းဖယ်ရှားရန်',
                              ),
                              onPressed: saving
                                  ? null
                                  : tap(() {
                                      _phones[i].dispose();
                                      _phones.removeAt(i);
                                      ref
                                          .read(shopFormProvider.notifier)
                                          .removePhone(i);
                                    }),
                              icon: Icon(
                                LucideIcons.trash2,
                                size: 18,
                                color: palette.destructive,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                if (errors['phones'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      profileErrorText(context, errors['phones']!.first),
                      style: TextStyle(
                        color: palette.authError,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                if (_phones.length < 3)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GlassTextButton(
                      label: context.tr('Add phone', 'ဖုန်းထည့်ရန်'),
                      onPressed: saving
                          ? null
                          : () {
                              _phones.add(TextEditingController());
                              ref.read(shopFormProvider.notifier).addPhone();
                            },
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  context.tr(
                    'Shop location (optional)',
                    'ဆိုင်တည်နေရာ (ရွေးချယ်နိုင်)',
                  ),
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                regions.when(
                  loading: () => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      context.tr('Loading locations…', 'တည်နေရာများ ရယူနေသည်…'),
                      style: TextStyle(color: palette.muted, fontSize: 12.5),
                    ),
                  ),
                  error: (_, _) => Align(
                    alignment: Alignment.centerLeft,
                    child: GlassTextButton(
                      label: context.tr(
                        'Retry locations',
                        'တည်နေရာ ထပ်စမ်းရန်',
                      ),
                      onPressed: () => ref.invalidate(regionsTreeProvider),
                    ),
                  ),
                  data: (tree) {
                    RegionNode? selectedRegion;
                    for (final region in tree) {
                      if (region.id == form.regionId) {
                        selectedRegion = region;
                        break;
                      }
                    }
                    final districts =
                        selectedRegion?.districts ?? const <DistrictNode>[];
                    DistrictNode? selectedDistrict;
                    for (final district in districts) {
                      if (district.id == form.districtId) {
                        selectedDistrict = district;
                        break;
                      }
                    }
                    final townships =
                        selectedDistrict?.townships ?? const <TownshipNode>[];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GlassSelectField<int>(
                          label: context.tr(
                            'Region',
                            'တိုင်းဒေသကြီး / ပြည်နယ်',
                          ),
                          value: selectedRegion?.id ?? -1,
                          choices: {
                            -1: context.tr('Choose…', 'ရွေးပါ…'),
                            for (final region in tree) region.id: region.name,
                          },
                          onChanged: saving
                              ? null
                              : (value) {
                                  if (value == null) return;
                                  ref
                                      .read(shopFormProvider.notifier)
                                      .setRegion(value == -1 ? null : value);
                                },
                          topMargin: 6,
                        ),
                        GlassSelectField<int>(
                          label: context.tr('District', 'ခရိုင်'),
                          value: selectedDistrict?.id ?? -1,
                          choices: {
                            -1: context.tr('Choose…', 'ရွေးပါ…'),
                            for (final district in districts)
                              district.id: district.name,
                          },
                          onChanged: saving || selectedRegion == null
                              ? null
                              : (value) {
                                  if (value == null) return;
                                  ref
                                      .read(shopFormProvider.notifier)
                                      .setDistrict(value == -1 ? null : value);
                                },
                          topMargin: 10,
                        ),
                        GlassSelectField<String>(
                          label: context.tr('Township', 'မြို့နယ်'),
                          value: form.township ?? '',
                          choices: {
                            '': context.tr('Choose…', 'ရွေးပါ…'),
                            for (final township in townships)
                              township.slug: township.name,
                          },
                          onChanged: saving || selectedDistrict == null
                              ? null
                              : (value) {
                                  ref
                                      .read(shopFormProvider.notifier)
                                      .setTownship(
                                        value == null || value.isEmpty
                                            ? null
                                            : value,
                                      );
                                },
                          topMargin: 10,
                        ),
                      ],
                    );
                  },
                ),
                GlassField(
                  label: context.tr('Address', 'လိပ်စာ'),
                  controller: _address,
                  hintText: 'No. 12, Yangon',
                  leadingIcon: LucideIcons.mapPin,
                  maxLength: 255,
                  enabled: !saving,
                  onChanged: (v) =>
                      ref.read(shopFormProvider.notifier).setAddress(v),
                  errorText: _fieldError(errors, 'address'),
                ),
                GlassField(
                  label: context.tr('Opening hours', 'ဖွင့်ချိန်'),
                  controller: _openingHours,
                  hintText: 'Mon–Sat 9:00–18:00',
                  leadingIcon: LucideIcons.clock,
                  maxLength: 255,
                  enabled: !saving,
                  onChanged: (v) =>
                      ref.read(shopFormProvider.notifier).setOpeningHours(v),
                  errorText: _fieldError(errors, 'opening_hours'),
                ),
                GlassField(
                  label: context.tr('Facebook page', 'Facebook စာမျက်နှာ'),
                  controller: _facebook,
                  hintText: 'https://facebook.com/…',
                  leadingIcon: LucideIcons.globe,
                  maxLength: 255,
                  keyboardType: TextInputType.url,
                  enabled: !saving,
                  onChanged: (v) =>
                      ref.read(shopFormProvider.notifier).setFacebookUrl(v),
                  errorText: _fieldError(errors, 'facebook_url'),
                ),
                const SizedBox(height: 16),
                GlassPrimaryButton(
                  label: isUpgradeMode
                      ? context.tr(
                          'Upgrade to business',
                          'လုပ်ငန်းအကောင့်သို့ အဆင့်မြှင့်ရန်',
                        )
                      : context.tr('Save', 'သိမ်းမည်'),
                  auth: false,
                  loading: saving,
                  onPressed: saving
                      ? null
                      : () => _save(upgrade: isUpgradeMode),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ProfileSubPageScaffold(
      title: title,
      trailing: user?.isBusiness == true && shop != null
          ? GlassChip(
              label: shop.isPublic == true
                  ? context.tr('Public', 'အများမြင်')
                  : context.tr('Not public', 'အများမမြင်'),
              variant: shop.isPublic == true
                  ? GlassChipVariant.success
                  : GlassChipVariant.neutral,
            )
          : null,
      onBack: () async {
        final discard = await _confirmDiscard();
        if (!discard || !mounted || !context.mounted) return;
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/profile');
        }
      },
      child: ProfileContentWidth(child: body),
    );
  }
}

class _CoverPreview extends StatelessWidget {
  const _CoverPreview({
    required this.shop,
    required this.uploading,
    required this.onPick,
  });
  final Shop? shop;
  final bool uploading;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final url = shop?.cover?.large ?? shop?.cover?.medium;
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [palette.brand.withValues(alpha: 0.35), palette.activePill],
        ),
      ),
    );
    return Semantics(
      button: true,
      label: context.tr('Change cover', 'မျက်နှာဖုံးပုံ ပြောင်းရန်'),
      child: GestureDetector(
        onTap: uploading ? null : tap(onPick),
        child: AspectRatio(
          aspectRatio: 3,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (url == null)
                  fallback
                else
                  CachedNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.cover,
                    errorListener: (_) {},
                    errorWidget: (_, _, _) => fallback,
                  ),
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x99111c34),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: palette.rim),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          LucideIcons.camera,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          shop?.cover == null
                              ? context.tr(
                                  'Upload cover',
                                  'မျက်နှာဖုံးပုံ တင်ရန်',
                                )
                              : context.tr(
                                  'Change cover',
                                  'မျက်နှာဖုံးပုံ ပြောင်းရန်',
                                ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (uploading)
                  const ColoredBox(
                    color: Color(0x66000000),
                    child: Center(
                      child: SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      ),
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

class _LogoPreview extends StatelessWidget {
  const _LogoPreview({
    required this.shop,
    required this.uploading,
    required this.onPick,
  });
  final Shop? shop;
  final bool uploading;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final url = shop?.logo?.medium ?? shop?.logo?.thumb;
    final initial = (shop?.name.trim().isNotEmpty ?? false)
        ? shop!.name.trim()[0].toUpperCase()
        : 'S';
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: palette.ctaGradient),
      ),
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
    return GestureDetector(
      onTap: uploading ? null : tap(onPick),
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              width: 68,
              height: 68,
              child: url == null
                  ? fallback
                  : CachedNetworkImage(
                      memCacheWidth: thumbnailWidth(context, 68),
                      imageUrl: url,
                      fit: BoxFit.cover,
                      errorListener: (_) {},
                      errorWidget: (_, _, _) => fallback,
                    ),
            ),
          ),
          if (uploading)
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: const Color(0x66000000),
              ),
              child: const Center(
                child: SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
