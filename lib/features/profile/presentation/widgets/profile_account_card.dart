import 'package:sone_see_yar/shared/widgets/thumbnail_size.dart';
import 'package:sone_see_yar/core/services/taps.dart';

import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_chip.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../auth/application/providers/auth_providers.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../../auth/data/models/region_tree_dto.dart';
import '../../../locations/application/services/listing_location_cache.dart';
import '../../../shop/domain/entities/shop.dart';

class ProfileAccountCard extends ConsumerWidget {
  const ProfileAccountCard({
    super.key,
    required this.user,
    this.shop,
    this.pointsBalance,
    required this.onEdit,
    required this.onShopSettings,
    required this.onViewShop,
    required this.onCreateShop,
    this.onAvatarTap,
    this.avatarPreview,
    this.uploadingAvatar = false,
  });

  final CurrentUser user;
  final Shop? shop;
  final int? pointsBalance;
  final VoidCallback onEdit;
  final VoidCallback onShopSettings;
  final VoidCallback onViewShop;
  final VoidCallback onCreateShop;
  final VoidCallback? onAvatarTap;
  final Uint8List? avatarPreview;
  final bool uploadingAvatar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listingTree = user.listingTownshipId == null
        ? const <RegionNode>[]
        : (ref.watch(regionsTreeProvider).value ?? const <RegionNode>[]);
    final match = findListingTownship(listingTree, id: user.listingTownshipId);
    final listingLocation = [
      if (match != null && match.label.isNotEmpty) match.label,
      if ((user.listingAddress ?? '').trim().isNotEmpty)
        user.listingAddress!.trim(),
    ].join(', ');
    return GlassPanel(
      radius: 26,
      blur: 24,
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
      child: user.isBusiness
          ? _buildBusiness(context)
          : _buildIndividual(context, listingLocation),
    );
  }

  Widget _buildIndividual(BuildContext context, String listingLocation) {
    final palette = AppPalette.of(context);
    final effectivePoints = pointsBalance ?? user.pointsBalance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Semantics(
            button: true,
            label: context.tr(
              'Change profile photo',
              'ပရိုဖိုင် ဓာတ်ပုံ ပြောင်းရန်',
            ),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: tap(onAvatarTap ?? onEdit),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  _Avatar(
                    image: user.avatar,
                    name: user.name,
                    size: 96,
                    preview: avatarPreview,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: palette.ctaGradient),
                        border: Border.all(color: palette.bg, width: 2.5),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x38245aca),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        LucideIcons.camera,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (uploadingAvatar)
                    Container(
                      width: 96,
                      height: 96,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0x66000000),
                      ),
                      child: const Center(
                        child: SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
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
        const SizedBox(height: 12),
        Text(
          user.name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: palette.ink,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          user.phone ?? user.email ?? user.pendingEmail ?? '',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: palette.muted,
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (listingLocation.isNotEmpty) ...[
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.mapPin, size: 14, color: palette.muted),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  listingLocation,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (effectivePoints != null) ...[
          const SizedBox(height: 8),
          Text(
            context.tr(
              '$effectivePoints points',
              'ပွိုင့် $effectivePoints',
              '$effectivePoints 积分',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.brand,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        if (user.isVerified) ...[
          const SizedBox(height: 8),
          Center(
            child: GlassChip(
              label: context.tr('Verified', 'အတည်ပြုပြီး'),
              variant: GlassChipVariant.success,
              icon: LucideIcons.badgeCheck,
            ),
          ),
        ],
        if (user.memberSince != null) ...[
          const SizedBox(height: 8),
          Text(
            context
                .tr('Member since :date', ':date မှစ၍ အဖွဲ့ဝင်')
                .replaceAll(
                  ':date',
                  formatYangon(user.memberSince, pattern: 'MMM yyyy'),
                ),
            textAlign: TextAlign.center,
            style: TextStyle(color: palette.muted, fontSize: 12),
          ),
        ],
        const SizedBox(height: 14),
        GlassSecondaryButton(
          label: context.tr('Edit profile', 'ကိုယ်ရေးအချက်အလက် ပြင်ရန်'),
          icon: LucideIcons.pencil,
          minHeight: 44,
          onPressed: tap(onEdit),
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
    final effectivePoints = pointsBalance ?? user.pointsBalance;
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
                      if (effectivePoints != null)
                        GlassChip(
                          label: context.tr(
                            '$effectivePoints points',
                            'ပွိုင့် $effectivePoints',
                            '$effectivePoints 积分',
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
  const _Avatar({
    required this.image,
    required this.name,
    required this.size,
    this.preview,
  });
  final ImageUrls? image;
  final String name;
  final double size;
  final Uint8List? preview;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final url = image?.medium ?? image?.thumb ?? image?.large;
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    final fallback = Container(
      color: palette.isDark ? const Color(0xff24344d) : const Color(0xffe2edff),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: palette.brand,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final Widget imageChild;
    if (preview != null) {
      imageChild = Image.memory(
        preview!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    } else if (url != null) {
      imageChild = CachedNetworkImage(
        memCacheWidth: thumbnailWidth(context, size),
        imageUrl: url,
        fit: BoxFit.cover,
        errorListener: (_) {},
        errorWidget: (_, _, _) => fallback,
      );
    } else {
      imageChild = fallback;
    }
    return Semantics(
      image: true,
      label: 'Profile photo of $name',
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: palette.ctaGradient),
          boxShadow: const [
            BoxShadow(
              color: Color(0x2e245aca),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: ClipOval(child: imageChild),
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
                memCacheWidth: thumbnailWidth(context, 68),
                imageUrl: imageUrl!,
                fit: BoxFit.cover,
                errorListener: (_) {},
                errorWidget: (_, _, _) => fallback,
              ),
      ),
    );
  }
}
