import 'package:sone_see_yar/shared/widgets/thumbnail_size.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/image_picker_service.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/models/payload.dart';
import '../../../../shared/widgets/frost.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_chip.dart';
import '../../../../shared/widgets/glass/glass_dialog.dart';
import '../../../../shared/widgets/glass/glass_toast.dart';
import '../../../../shared/widgets/photo_source.dart';
import '../../../profile/presentation/utils/profile_copy.dart';
import '../../application/controllers/edit_listing_controller.dart';
import 'publish_steps.dart' show PublishStepHeader;

class EditPhotosStep extends ConsumerWidget {
  const EditPhotosStep({
    super.key,
    required this.listingId,
    required this.images,
    required this.requiredPhotos,
    required this.maxImages,
  });

  final String listingId;
  final List<Fields> images;
  final bool requiredPhotos;
  final int maxImages;

  Future<void> _showFailure(
    BuildContext context,
    WidgetRef ref,
    String fallback,
  ) async {
    if (!context.mounted) return;
    final state = ref.read(editListingControllerProvider(listingId));
    final code = state.fieldErrors['image']?.first;
    final message = code != null
        ? profileErrorText(context, code)
        : state.failure?.message ?? fallback;
    showGlassToast(context, message, tone: GlassBannerTone.error);
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(
      editListingControllerProvider(listingId).notifier,
    );
    if (ref.read(editListingControllerProvider(listingId)).isPending('photo')) {
      return;
    }
    final source = await choosePhotoSource(context);
    if (source == null || !context.mounted) return;
    try {
      final image = await ref
          .read(imagePickerServiceProvider)
          .pickImage(
            source: source,
            maxWidth: 1800,
            maxHeight: 1800,
            imageQuality: 80,
          );
      if (image == null || !context.mounted) return;
      final ok = await controller.uploadPhoto(image);
      if (!context.mounted) return;
      if (!ok) {
        await _showFailure(
          context,
          ref,
          context.tr(
            'Could not upload photo. Try again.',
            'ဓာတ်ပုံ တင်၍ မရပါ။ ထပ်စမ်းပါ။',
          ),
        );
      }
    } on ImagePickException catch (error) {
      if (!context.mounted) return;
      showGlassToast(
        context,
        profileErrorText(context, error.code),
        tone: GlassBannerTone.error,
      );
    } catch (_) {
      if (!context.mounted) return;
      showGlassToast(
        context,
        context.tr(
          'Could not upload photo. Try again.',
          'ဓာတ်ပုံ တင်၍ မရပါ။ ထပ်စမ်းပါ။',
        ),
        tone: GlassBannerTone.error,
      );
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Fields image,
  ) async {
    final id = image['id']?.toString();
    if (id == null || id.isEmpty) return;
    final confirmed = await showGlassDialog(
      context: context,
      title: context.tr('Delete this photo?', 'ဤဓာတ်ပုံကို ဖျက်မည်လား။'),
      message: context.tr(
        'The photo will be removed from your listing.',
        'ဤဓာတ်ပုံကို ကြော်ငြာမှ ဖယ်ရှားပါမည်။',
      ),
      confirmLabel: context.tr('Delete', 'ဖျက်ရန်'),
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final ok = await ref
        .read(editListingControllerProvider(listingId).notifier)
        .deletePhoto(id);
    if (!context.mounted) return;
    if (!ok) {
      await _showFailure(
        context,
        ref,
        context.tr(
          'Could not delete photo. Try again.',
          'ဓာတ်ပုံ ဖျက်၍ မရပါ။ ထပ်စမ်းပါ။',
        ),
      );
    }
  }

  Future<void> _move(
    BuildContext context,
    WidgetRef ref,
    int from,
    int to,
  ) async {
    if (to < 0 || to >= images.length) return;
    final ids = [for (final image in images) image['id']?.toString() ?? ''];
    if (ids.any((id) => id.isEmpty)) return;
    final item = ids.removeAt(from);
    ids.insert(to, item);
    final ok = await ref
        .read(editListingControllerProvider(listingId).notifier)
        .reorderPhotos(ids);
    if (!context.mounted) return;
    if (!ok) {
      await _showFailure(
        context,
        ref,
        context.tr(
          'Could not reorder photos. Try again.',
          'ဓာတ်ပုံ အစီအစဉ် ပြောင်း၍ မရပါ။ ထပ်စမ်းပါ။',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final action = ref.watch(editListingControllerProvider(listingId));
    final busy = action.isPending('photo');
    final canAdd = images.length < maxImages && !busy;
    final help = requiredPhotos
        ? context
              .tr(
                'Add up to :max photos. The first is the cover.',
                'ဓာတ်ပုံ :max ပုံအထိ ထည့်ပါ။ ပထမပုံသည် မျက်နှာဖုံးဖြစ်သည်။',
              )
              .replaceAll(':max', '$maxImages')
        : context
              .tr(
                'Photos are optional (up to :max).',
                'ဓာတ်ပုံများသည် မဖြစ်မနေ မလိုပါ (:max ပုံအထိ)။',
              )
              .replaceAll(':max', '$maxImages');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PublishStepHeader(
          title: context.tr('Photos', 'ဓာတ်ပုံများ'),
          subtitle: help,
          trailing: GlassChip(
            label: '${images.length}/$maxImages',
            variant: images.isEmpty && requiredPhotos
                ? GlassChipVariant.neutral
                : GlassChipVariant.brand,
          ),
        ),
        const SizedBox(height: 16),
        Frost(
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (busy)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: LinearProgressIndicator(
                      minHeight: 4,
                      color: palette.brand,
                      backgroundColor: palette.line.withValues(alpha: 0.4),
                    ),
                  ),
                if (images.isEmpty)
                  _EditEmptyPhotos(
                    onTap: canAdd ? () => _add(context, ref) : null,
                  )
                else ...[
                  _EditCoverPhoto(
                    image: images.first,
                    busy: busy,
                    onDelete: () => _delete(context, ref, images.first),
                  ),
                  if (images.length > 1) ...[
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: images.length - 1,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                          ),
                      itemBuilder: (context, index) {
                        final imageIndex = index + 1;
                        return _EditPhotoTile(
                          key: ValueKey('edit-photo-slot-$imageIndex'),
                          image: images[imageIndex],
                          count: images.length,
                          busy: busy,
                          onDelete: () =>
                              _delete(context, ref, images[imageIndex]),
                          onMoveEarlier: imageIndex > 0
                              ? () => _move(
                                  context,
                                  ref,
                                  imageIndex,
                                  imageIndex - 1,
                                )
                              : null,
                          onSetCover: () => _move(context, ref, imageIndex, 0),
                        );
                      },
                    ),
                  ],
                  if (canAdd) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: GlassSecondaryButton(
                        label: context.tr('Add photo', 'ဓာတ်ပုံ ထည့်ရန်'),
                        icon: LucideIcons.plus,
                        minHeight: 42,
                        onPressed: () => _add(context, ref),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EditPhotoImage extends StatelessWidget {
  const _EditPhotoImage({required this.image});
  final Fields image;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final url =
        image['medium']?.toString() ??
        image['thumb']?.toString() ??
        image['large']?.toString();
    if (url == null || url.isEmpty) {
      return ColoredBox(
        color: palette.isDark
            ? const Color(0xff18253a)
            : const Color(0xffe7eefb),
        child: Center(
          child: Icon(LucideIcons.image, size: 26, color: palette.muted),
        ),
      );
    }
    return CachedNetworkImage(
      memCacheWidth: thumbnailWidth(context, 128),
      imageUrl: url,
      fit: BoxFit.cover,
      errorListener: (_) {},
      errorWidget: (_, _, _) => ColoredBox(
        color: palette.isDark
            ? const Color(0xff18253a)
            : const Color(0xffe7eefb),
        child: Center(
          child: Icon(LucideIcons.imageOff, size: 26, color: palette.muted),
        ),
      ),
    );
  }
}

class _EditEmptyPhotos extends StatelessWidget {
  const _EditEmptyPhotos({required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final label = context.tr('Add photos', 'ဓာတ်ပုံ ထည့်မည်');
    return SizedBox(
      height: 168,
      child: PressScale(
        enabled: onTap != null,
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
                Icon(LucideIcons.image, size: 26, color: palette.brand),
                const SizedBox(height: 10),
                Text(
                  label,
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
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

class _EditCoverPhoto extends StatelessWidget {
  const _EditCoverPhoto({
    required this.image,
    required this.busy,
    required this.onDelete,
  });

  final Fields image;
  final bool busy;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return SizedBox(
      key: const ValueKey('edit-cover-slot'),
      height: 168,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: _EditPhotoImage(image: image),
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
          Positioned(
            left: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  colors: [palette.authCtaStart, palette.authCtaEnd],
                ),
              ),
              child: Text(
                context.tr('Cover', 'မျက်နှာဖုံး'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Positioned(
            right: 8,
            bottom: 8,
            child: _EditCircleButton(
              icon: LucideIcons.x,
              semanticLabel: context.tr('Delete photo', 'ဓာတ်ပုံ ဖျက်မည်'),
              onTap: busy ? null : onDelete,
            ),
          ),
        ],
      ),
    );
  }
}

class _EditPhotoTile extends StatelessWidget {
  const _EditPhotoTile({
    super.key,
    required this.image,
    required this.count,
    required this.busy,
    required this.onDelete,
    required this.onMoveEarlier,
    required this.onSetCover,
  });

  final Fields image;
  final int count;
  final bool busy;
  final VoidCallback onDelete;
  final VoidCallback? onMoveEarlier;
  final VoidCallback onSetCover;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: _EditPhotoImage(image: image),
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
          child: _EditCircleButton(
            icon: LucideIcons.star,
            semanticLabel: context.tr(
              'Set as cover',
              'မျက်နှာဖုံးအဖြစ် ရွေးမည်',
            ),
            onTap: busy ? null : onSetCover,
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
                _EditCircleButton(
                  icon: LucideIcons.chevronLeft,
                  semanticLabel: context.tr(
                    'Move photo earlier',
                    'ဓာတ်ပုံကို ရှေ့သို့ ရွှေ့မည်',
                  ),
                  onTap: busy ? null : onMoveEarlier,
                  size: 24,
                )
              else
                const SizedBox.shrink(),
              _EditCircleButton(
                icon: LucideIcons.x,
                semanticLabel: context.tr('Delete photo', 'ဓာတ်ပုံ ဖျက်မည်'),
                onTap: busy ? null : onDelete,
                size: 24,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EditCircleButton extends StatelessWidget {
  const _EditCircleButton({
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
