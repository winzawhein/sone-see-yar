import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/frost.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_field.dart';
import '../../application/controllers/auth_flow_controller.dart';
import '../../application/providers/auth_providers.dart';
import '../../data/models/region_tree_dto.dart';

class BusinessShopFields extends ConsumerWidget {
  const BusinessShopFields({
    super.key,
    required this.addressController,
    required this.openingHoursController,
    required this.descriptionController,
    required this.addressFocus,
    required this.openingHoursFocus,
    required this.descriptionFocus,
  });

  final TextEditingController addressController;
  final TextEditingController openingHoursController;
  final TextEditingController descriptionController;
  final FocusNode addressFocus;
  final FocusNode openingHoursFocus;
  final FocusNode descriptionFocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final flow = ref.watch(authFlowControllerProvider);
    final draft = flow.draft;
    final errors = flow.fieldErrors;
    final controller = ref.read(authFlowControllerProvider.notifier);
    final regions = ref.watch(regionsTreeProvider);
    final isEmail = flow.isEmail;
    final verifiedContact = flow.normalizedIdentifier ?? flow.identifierInput;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        Frost(
          radius: 16,
          blur: 18,
          rim: palette.authBorder.toARGB32(),
          colors: [palette.authPaper, palette.authPaper],
          shadow: false,
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isEmail ? LucideIcons.mail : LucideIcons.phone,
                  size: 18,
                  color: palette.authHint,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEmail
                            ? context.tr(
                                'Verified email',
                                'အတည်ပြုပြီး အီးမေးလ်',
                                '已验证邮箱',
                              )
                            : context.tr(
                                'Shop contact number',
                                'ဆိုင်ဆက်သွယ်ရန်ဖုန်း',
                                '店铺联系电话',
                              ),
                        style: TextStyle(
                          color: palette.authHint,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        verifiedContact,
                        style: TextStyle(
                          color: palette.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isEmail
                            ? context.tr(
                                'Your verified email is used for this account. You can add shop phone numbers later in Shop settings.',
                                'အတည်ပြုထားသော အီးမေးလ်ကို ဤအကောင့်အတွက် သုံးပါသည်။ နောက်ပိုင်း ဆိုင်ဆက်တင်များတွင် ဆိုင်ဖုန်းနံပါတ်များ ထည့်နိုင်ပါသည်။',
                                '此邮箱已用于验证账户。之后可在店铺设置中添加店铺电话。',
                              )
                            : context.tr(
                                'Your verified number will be used on your shop page. You can change it later in Shop settings.',
                                'အတည်ပြုထားသော နံပါတ်ကို သင့်ဆိုင်စာမျက်နှာတွင် သုံးပါမည်။ နောက်ပိုင်း ဆိုင်ဆက်တင်များတွင် ပြောင်းနိုင်ပါသည်။',
                                '店铺主页将显示您已验证的号码，之后可在店铺设置中修改。',
                              ),
                        style: TextStyle(
                          color: palette.authHint,
                          fontSize: 11.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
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
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: palette.authAccent,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  context.tr('Loading locations…', 'တည်နေရာများ ရယူနေသည်…'),
                  style: TextStyle(color: palette.authHint, fontSize: 12.5),
                ),
              ],
            ),
          ),
          error: (_, _) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr(
                      'Could not load locations. You can continue with your address.',
                      'တည်နေရာများ မရယူနိုင်ပါ။ လိပ်စာဖြင့် ဆက်လုပ်နိုင်ပါသည်။',
                    ),
                    style: TextStyle(color: palette.authHint, fontSize: 12.5),
                  ),
                ),
                GlassTextButton(
                  label: context.tr('Retry', 'ထပ်စမ်းရန်'),
                  onPressed: () => ref.invalidate(regionsTreeProvider),
                ),
              ],
            ),
          ),
          data: (tree) {
            RegionNode? selectedRegion;
            for (final region in tree) {
              if (region.id == draft.regionId) {
                selectedRegion = region;
                break;
              }
            }
            final districts =
                selectedRegion?.districts ?? const <DistrictNode>[];
            DistrictNode? selectedDistrict;
            for (final district in districts) {
              if (district.id == draft.districtId) {
                selectedDistrict = district;
                break;
              }
            }
            final townships = selectedDistrict?.townships ?? const [];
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
                    controller.setRegion(value == -1 ? null : value);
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
                  onChanged: selectedRegion == null
                      ? null
                      : (value) {
                          if (value == null) return;
                          controller.setDistrict(value == -1 ? null : value);
                        },
                  enabled: selectedRegion != null,
                  topMargin: 10,
                ),
                GlassSelectField<String>(
                  label: context.tr('Township', 'မြို့နယ်'),
                  value: draft.township ?? '',
                  choices: {
                    '': context.tr('Choose…', 'ရွေးပါ…'),
                    for (final township in townships)
                      township.slug: township.name,
                  },
                  onChanged: selectedDistrict == null
                      ? null
                      : (value) {
                          controller.setTownship(
                            value == null || value.isEmpty ? null : value,
                          );
                        },
                  enabled: selectedDistrict != null,
                  topMargin: 10,
                ),
              ],
            );
          },
        ),
        GlassField(
          label: context.tr('Shop address', 'ဆိုင်လိပ်စာ'),
          controller: addressController,
          focusNode: addressFocus,
          hintText: 'No. 12, Yangon',
          leadingIcon: LucideIcons.mapPin,
          maxLength: 255,
          textCapitalization: TextCapitalization.sentences,
          autofillHints: const [AutofillHints.fullStreetAddress],
          onChanged: controller.setAddress,
          errorText: errors['address']?.first,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 2),
          child: Text(
            context.tr(
              'Additional details (optional)',
              'ထပ်ဆောင်းအချက်များ (ရွေးချယ်နိုင်)',
            ),
            style: TextStyle(
              color: palette.ink,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        GlassField(
          label: context.tr(
            'Opening hours (optional)',
            'ဖွင့်ချိန် (ရွေးချယ်နိုင်)',
          ),
          controller: openingHoursController,
          focusNode: openingHoursFocus,
          hintText: 'Mon–Sat 9:00–18:00',
          leadingIcon: LucideIcons.clock,
          maxLength: 255,
          onChanged: controller.setOpeningHours,
          errorText: errors['opening_hours']?.first,
        ),
        GlassField(
          label: context.tr(
            'About the business (optional)',
            'လုပ်ငန်းအကြောင်း (ရွေးချယ်နိုင်)',
          ),
          controller: descriptionController,
          focusNode: descriptionFocus,
          hintText: context.tr(
            'New and used phones in Mandalay.',
            'မန္တလေးရှိ အသစ်နှင့် အသုံးပြုပြီး ဖုန်းများ။',
          ),
          leadingIcon: LucideIcons.building2,
          maxLines: 3,
          minLines: 3,
          maxLength: 2000,
          textCapitalization: TextCapitalization.sentences,
          onChanged: controller.setDescription,
          errorText: errors['description']?.first,
        ),
      ],
    );
  }
}
