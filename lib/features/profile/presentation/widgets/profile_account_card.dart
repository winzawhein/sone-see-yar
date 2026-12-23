import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_chip.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../../shop/domain/entities/shop.dart';

class ProfileAccountCard extends StatelessWidget {
  const ProfileAccountCard({
    super.key,
    required this.user,
    this.shop,
    this.pointsBalance,
    required this.onEdit,
    required this.onShopSettings,
    required this.onViewShop,
    required this.onCreateShop,
  });

  final CurrentUser user;
  final Shop? shop;
  final int? pointsBalance;
  final VoidCallback onEdit;
  final VoidCallback onShopSettings;
  final VoidCallback onViewShop;
  final VoidCallback onCreateShop;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: 24,
      blur: 24,
      padding: const EdgeInsets.all(18),
      child: user.isBusiness
          ? _buildBusiness(context)
          : _buildIndividual(context),
    );
  }

  Widget _buildIndividual(BuildContext context) {
    final palette = AppPalette.of(context);
    final preferences = user.listingPreferences;
    final listingLocation = [
      if ((preferences?.location?.label ?? preferences?.location?.name ?? '')
          .trim()
          .isNotEmpty)
        (preferences?.location?.label ?? preferences?.location?.name ?? '')
            .trim(),
      if ((preferences?.address ?? '').trim().isNotEmpty)
        preferences!.address!.trim(),
    ].join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onEdit,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _Avatar(image: user.avatar, name: user.name, size: 82),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: palette.ctaGradient),
                        border: Border.all(color: palette.bg, width: 2),
                      ),
                      child: const Icon(
                        LucideIcons.camera,
                        size: 13,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (user.isVerified)
                        GlassChip(
                          label: context.tr('Verified', 'အတည်ပြုပြီး'),
                          variant: GlassChipVariant.success,
                          icon: LucideIcons.badgeCheck,
                        ),
                      GlassChip(
                        label: context.tr('Individual', 'တစ်ဦးချင်း'),
                        variant: GlassChipVariant.glass,
                      ),
                      if (pointsBalance != null)
                        GlassChip(
                          label: context.tr(
                            '$pointsBalance points',
                            'ပွိုင့် $pointsBalance',
                            '$pointsBalance 积分',
                          ),
                          variant: GlassChipVariant.brand,
                          icon: LucideIcons.star,
                        ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    user.phone,
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (listingLocation.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          LucideIcons.mapPin,
                          size: 13,
                          color: palette.muted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            listingLocation,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.muted,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (user.memberSince != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      context
                          .tr('Member since :date', ':date မှစ၍ အဖွဲ့ဝင်')
                          .replaceAll(
                            ':date',
                            formatYangon(user.memberSince, pattern: 'MMM yyyy'),
                          ),
                      style: TextStyle(color: palette.muted, fontSize: 12.5),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: GlassTextButton(
            label: context.tr('Edit profile', 'ကိုယ်ရေးအချက်အလက် ပြင်ရန်'),
            onPressed: onEdit,
          ),
        ),
      ],
    );
  }

  Widget _buildBusiness(BuildContext context) {
    final palette = AppPalette.of(context);
    final currentShop = shop;
    final title = currentShop?.name ?? user.name;
    final coverUrl = currentShop?.cover?.large ?? currentShop?.cover?.medium;
    final logoUrl = currentShop?.logo?.medium ?? currentShop?.logo?.thumb;
    final description = currentShop?.description;
    final location = currentShop?.locationLabel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 122,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: SizedBox.expand(
                  child: coverUrl == null
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: palette.isDark
                                  ? const [Color(0xff213a66), Color(0xff3a2b63)]
                                  : const [
                                      Color(0xffa9d9ff),
                                      Color(0xffc9b9ff),
                                    ],
                            ),
                          ),
                        )
                      : CachedNetworkImage(
                          imageUrl: coverUrl,
                          fit: BoxFit.cover,
                          errorListener: (_) {},
                          errorWidget: (_, _, _) => DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  palette.brand.withValues(alpha: 0.35),
                                  palette.activePill,
                                ],
                              ),
                            ),
                          ),
                        ),
                ),
              ),
              Positioned(
                left: 14,
                bottom: -18,
                child: _SquareLogo(imageUrl: logoUrl, name: title),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if ((currentShop?.isVerified ?? user.isVerified))
                        GlassChip(
                          label: context.tr('Verified', 'အတည်ပြုပြီး'),
                          variant: GlassChipVariant.success,
                          icon: LucideIcons.badgeCheck,
                        ),
                      if (pointsBalance != null)
                        GlassChip(
                          label: context.tr(
                            '$pointsBalance points',
                            'ပွိုင့် $pointsBalance',
                            '$pointsBalance 积分',
                          ),
                          variant: GlassChipVariant.brand,
                          icon: LucideIcons.star,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: context.tr('Edit profile', 'ကိုယ်ရေးအချက်အလက် ပြင်ရန်'),
              onPressed: onEdit,
              icon: Icon(LucideIcons.pencil, size: 19, color: palette.brand),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          description?.isNotEmpty == true
              ? description!
              : currentShop == null
              ? context.tr(
                  'Create your shop to start selling as a business.',
                  'လုပ်ငန်းအဖြစ် ရောင်းချရန် သင့်ဆိုင်ကို ဖန်တီးပါ။',
                )
              : context.tr('No description yet.', 'ဖော်ပြချက် မရှိသေးပါ။'),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: palette.muted, fontSize: 13, height: 1.45),
        ),
        if (location != null && location.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(LucideIcons.mapPin, size: 14, color: palette.muted),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: palette.muted, fontSize: 12.5),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (currentShop == null)
              GlassPrimaryButton(
                label: context.tr('Create shop', 'ဆိုင်ဖန်တီးရန်'),
                onPressed: onCreateShop,
                auth: false,
                minHeight: 44,
              )
            else
              GlassSecondaryButton(
                label: context.tr('Shop settings', 'ဆိုင် ဆက်တင်များ'),
                onPressed: onShopSettings,
                icon: LucideIcons.store,
                minHeight: 44,
              ),
            if (currentShop != null && currentShop.isPublic == true)
              GlassSecondaryButton(
                label: context.tr('View shop', 'ဆိုင်ကြည့်ရန်'),
                onPressed: onViewShop,
                icon: LucideIcons.externalLink,
                minHeight: 44,
              ),
          ],
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.image, required this.name, required this.size});
  final ImageUrls? image;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final url = image?.medium ?? image?.thumb ?? image?.large;
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Semantics(
      image: true,
      label: 'Profile photo of $name',
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: palette.ctaGradient),
          boxShadow: const [
            BoxShadow(
              color: Color(0x2e245aca),
              blurRadius: 14,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: ClipOval(
          child: url == null
              ? Container(
                  color: palette.isDark
                      ? const Color(0xff24344d)
                      : const Color(0xffe2edff),
                  alignment: Alignment.center,
                  child: Text(
                    initial,
                    style: TextStyle(
                      color: palette.brand,
                      fontSize: size * 0.36,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              : CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.cover,
                  errorListener: (_) {},
                  errorWidget: (_, _, _) => Container(
                    color: palette.isDark
                        ? const Color(0xff24344d)
                        : const Color(0xffe2edff),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: TextStyle(
                        color: palette.brand,
                        fontSize: size * 0.36,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _SquareLogo extends StatelessWidget {
  const _SquareLogo({required this.imageUrl, required this.name});
  final String? imageUrl;
  final String name;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    final fallback = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: palette.ctaGradient),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 26,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    return Container(
      width: 68,
      height: 68,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: palette.isDark ? const Color(0xff1a2438) : Colors.white,
        boxShadow: const [
          BoxShadow(
            color: Color(0x33233d75),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: imageUrl == null
            ? fallback
            : CachedNetworkImage(
                imageUrl: imageUrl!,
                fit: BoxFit.cover,
                errorListener: (_) {},
                errorWidget: (_, _, _) => fallback,
              ),
      ),
    );
  }
}
