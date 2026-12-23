import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/services/taps.dart';
import '../../../../core/storage/snapshots.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/models/payload.dart';
import '../../../../shared/widgets/action_bar.dart';
import '../../../../shared/widgets/frost.dart';
import '../../../../shared/widgets/glass/glass_backdrop.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_dialog.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_states.dart';
import '../../../../shared/widgets/glass/glass_toast.dart';
import '../../../../shared/widgets/photo_source.dart';
import '../../../auth/application/providers/auth_providers.dart';
import '../../../auth/data/models/region_tree_dto.dart';
import '../../../profile/application/controllers/profile_controller.dart';
import '../../../profile/presentation/utils/profile_copy.dart';
import '../../application/controllers/edit_listing_controller.dart';
import '../../application/controllers/listing_location_prefill.dart';
import '../../application/controllers/my_listings_controller.dart';
import '../../application/controllers/publish_controller.dart';
import '../../application/controllers/publish_wizard_controller.dart';
import '../../application/providers/my_listings_providers.dart';
import '../widgets/edit_listing_photos.dart';
import '../widgets/publish_steps.dart';

class PublishPage extends ConsumerStatefulWidget {
  const PublishPage({super.key, this.editListingId});

  final String? editListingId;

  @override
  ConsumerState<PublishPage> createState() => _PublishState();
}

class _PublishState extends ConsumerState<PublishPage>
    with SingleTickerProviderStateMixin {
  late final _success = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    reverseDuration: const Duration(milliseconds: 240),
  );
  Timer? _dismiss;
  final _scroll = ScrollController();
  bool _editSeeding = false;
  bool _editLoaded = false;
  String? _editStatus;

  @override
  void initState() {
    super.initState();
    if (widget.editListingId == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _applyPrefill());
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(editListingControllerProvider(widget.editListingId!).notifier)
            .clearFeedback();
      });
    }
  }

  Future<void> _applyPrefill() async {
    if (!mounted || widget.editListingId != null) return;
    try {
      final prefill = await ref.read(listingLocationPrefillProvider.future);
      if (!mounted || prefill == null) return;
      ref.read(publishWizardProvider.notifier).applyPrefill(prefill);
    } catch (_) {
      /* Prefill is optional; the seller can still choose a location manually. */
    }
  }

  Future<void> _seedEdit(Fields details) async {
    var tree = const <RegionNode>[];
    try {
      tree = await ref.read(regionsTreeProvider.future);
    } catch (_) {
      /* Listing location ids/slugs from the response are enough when online. */
    }
    if (!mounted) return;
    _editStatus = details['status']?.toString();
    _editLoaded = true;
    ref.read(publishWizardProvider.notifier).loadListing(details, tree: tree);
  }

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
    _scroll.dispose();
    super.dispose();
  }

  void _published(String id) {
    if (!mounted || ref.read(publishProvider).asData?.value?.id != id) return;
    // Checking a previous submission must not erase a new draft.
    if (ref.read(publishProvider.notifier).submittedHere(id)) {
      ref.read(publishWizardProvider.notifier).reset();
      ref.invalidate(photosProvider);
    }
    ref.invalidate(publishProvider);
    _dismiss?.cancel();
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.removeCurrentSnackBar();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      final message = context.tr(
        'Listing published successfully!',
        'ကြော်ငြာ အောင်မြင်စွာ တင်ပြီးပါပြီ။',
      );
      router.go('/profile?tab=public');
      if (messenger != null) {
        showGlassToastOn(messenger, message, tone: GlassBannerTone.success);
      }
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _success.value = 1;
    } else {
      _success.forward(from: 0);
    }
    _dismiss = Timer(const Duration(seconds: 4), _hideSuccess);
  }

  void _exit() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  void _goBack({Fields? schema}) {
    final moved = ref.read(publishWizardProvider.notifier).back(schema: schema);
    if (!moved) _exit();
  }

  void _continue(Fields? schema) {
    final wizard = ref.read(publishWizardProvider);
    if (wizard.step == PublishStep.photos) {
      _submit(schema);
      return;
    }
    ref.read(publishWizardProvider.notifier).advance(schema: schema);
  }

  void _submit(Fields? schema) {
    if (schema == null) return;
    if (ref.read(onlineProvider).value == false) return;
    final wizard = ref.read(publishWizardProvider);
    final editingId = widget.editListingId;
    if (editingId != null) {
      final body = ref
          .read(publishWizardProvider.notifier)
          .buildUpdateBody(schema);
      FocusScope.of(context).unfocus();
      _saveEdit(editingId, Map.of(body));
      return;
    }
    final photos = ref.read(photosProvider);
    if (categoryRequiresPhotos(wizard.category) && photos.isEmpty) {
      ref.read(publishWizardProvider.notifier).requirePhotos();
      return;
    }
    final body = ref.read(publishWizardProvider.notifier).buildBody(schema);
    FocusScope.of(context).unfocus();
    ref.read(publishProvider.notifier).submit(Map.of(body), photos);
  }

  Future<void> _saveEdit(String id, Fields body) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final ok = await ref
        .read(editListingControllerProvider(id).notifier)
        .save(body);
    if (!mounted) return;
    if (!ok) return;
    final message =
        ref.read(editListingControllerProvider(id)).message ??
        context.tr('Listing updated.', 'ကြော်ငြာ ပြင်ပြီးပါပြီ။');
    ref.invalidate(myListingsProvider);
    ref.invalidate(myListingsCountsProvider);
    ref.invalidate(profileOverviewProvider);
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      final location = switch (_editStatus) {
        'inactive' => '/profile?tab=private',
        'sold' => '/profile?tab=sold',
        'removed' => '/profile?tab=rejected',
        _ => '/profile',
      };
      router.go(location);
      if (messenger != null) {
        showGlassToastOn(messenger, message, tone: GlassBannerTone.success);
      }
    } else if (context.canPop()) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final editingId = widget.editListingId;
    final editing = editingId != null;
    final editAsync = editing
        ? ref.watch(listingForEditProvider(editingId))
        : null;
    final editAction = editing
        ? ref.watch(editListingControllerProvider(editingId))
        : null;
    final editDetails = editAsync?.value;
    if (editing) {
      ref.listen<EditListingActionState>(
        editListingControllerProvider(editingId),
        (previous, next) {
          if (!mounted) return;
          final failure = next.failure;
          if (failure != null && failure != previous?.failure) {
            showGlassToast(
              context,
              profileFailureMessage(context, failure),
              tone: GlassBannerTone.error,
            );
          }
        },
      );
    }
    if (editing && editDetails != null && !_editSeeding && !_editLoaded) {
      _editSeeding = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _seedEdit(editDetails);
      });
    }
    final editingLoading = editing && !_editLoaded;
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
    ref.listen<PublishStep>(
      publishWizardProvider.select((state) => state.step),
      (previous, next) {
        if (previous == next) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_scroll.hasClients) return;
          if (MediaQuery.disableAnimationsOf(context)) {
            _scroll.jumpTo(0);
          } else {
            _scroll.animateTo(
              0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
            );
          }
        });
      },
    );
    // Keep selected photos alive while moving across wizard steps.
    ref.watch(photosProvider);
    final wizard = ref.watch(publishWizardProvider);
    final slug = wizard.category;
    final schemaAsync = slug == null ? null : ref.watch(schemaProvider(slug));
    final schema = schemaAsync?.value?.value;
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
    final publishState = ref.watch(publishProvider);
    final hasStatus =
        !editing &&
        (publishState.isLoading ||
            publishState.hasError ||
            (publishState.value?.status != null &&
                publishState.value?.status != 'active'));
    final savingEdit = editAction?.isPending('save') ?? false;
    final busy = uploading || accepted || savingEdit;
    final limits = ref.watch(limitsProvider).value;
    final maxImages = (limits?['max_listing_images'] as num?)?.toInt() ?? 10;
    final steps = <PublishStep>[
      PublishStep.category,
      PublishStep.details,
      if (categoryAttributes(schema).isNotEmpty) PublishStep.fields,
      PublishStep.location,
      PublishStep.photos,
    ];
    var stepIndex = steps.indexOf(wizard.step);
    if (stepIndex < 0) stepIndex = 0;
    // Choosing a category moves straight to details, so the first step has
    // no primary button of its own.
    final showPrimary =
        !accepted && !editingLoading && wizard.step != PublishStep.category;
    final isPhotos = wizard.step == PublishStep.photos;
    final canContinue = switch (wizard.step) {
      PublishStep.category => wizard.category != null,
      PublishStep.details || PublishStep.fields => schema != null,
      PublishStep.location => true,
      PublishStep.photos => false,
    };
    final canPublish = schema != null && !offline && !uploading && !savingEdit;
    final VoidCallback? primaryAction = !showPrimary
        ? null
        : isPhotos
        ? (canPublish ? () => _submit(schema) : null)
        : (canContinue && !busy ? () => _continue(schema) : null);
    final media = MediaQuery.of(context);
    final keyboardOpen = media.viewInsets.bottom > 0;
    final showNav = !keyboardOpen;
    final reduced = media.disableAnimations;
    final Widget stepWidget;
    if (editingLoading) {
      stepWidget = KeyedSubtree(
        key: const ValueKey('edit-loading'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PublishStepHeader(
              title: context.tr('Edit listing', 'ကြော်ငြာပြင်ရန်'),
              subtitle: context.tr(
                'Loading your listing…',
                'သင့်ကြော်ငြာကို ရယူနေသည်…',
              ),
            ),
            const SizedBox(height: 16),
            if (editAsync != null && editAsync.hasError)
              GlassErrorState(
                error: editAsync.error,
                message: context.tr(
                  'Could not load this listing. Check your connection.',
                  'ဤကြော်ငြာကို မရယူနိုင်ပါ။ အင်တာနက်ကို စစ်ပါ။',
                ),
                onRetry: () =>
                    ref.invalidate(listingForEditProvider(editingId)),
              )
            else
              const GlassLoading(cards: 3, cardHeight: 110),
          ],
        ),
      );
    } else {
      stepWidget = switch (wizard.step) {
        PublishStep.category => const CategoryStep(
          key: ValueKey('step-category'),
        ),
        PublishStep.details => const DetailsStep(key: ValueKey('step-details')),
        PublishStep.fields => const CategoryFieldsStep(
          key: ValueKey('step-fields'),
        ),
        PublishStep.location => const LocationStep(
          key: ValueKey('step-location'),
        ),
        PublishStep.photos =>
          editing
              ? EditPhotosStep(
                  key: const ValueKey('step-photos'),
                  listingId: editingId,
                  images: [
                    for (final image
                        in (editDetails?['images'] as List? ?? const [])
                            .whereType<Fields>())
                      image,
                  ],
                  requiredPhotos: categoryRequiresPhotos(wizard.category),
                  maxImages: maxImages,
                )
              : const PhotosStep(key: ValueKey('step-photos')),
      };
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: palette.isDark
            ? Brightness.light
            : Brightness.dark,
        statusBarBrightness: palette.isDark
            ? Brightness.dark
            : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: PopScope(
        canPop: !editingLoading && wizard.step == PublishStep.category,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (editingLoading || wizard.step == PublishStep.category) {
            _exit();
          } else {
            _goBack(schema: schema);
          }
        },
        child: Scaffold(
          extendBody: true,
          backgroundColor: Colors.transparent,
          resizeToAvoidBottomInset: true,
          body: Stack(
            fit: StackFit.expand,
            children: [
              const AuthBackdrop(),
              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    _Header(
                      title: editing
                          ? context.tr('Edit listing', 'ကြော်ငြာပြင်ရန်')
                          : context.tr('Create listing', 'ကြော်ငြာတင်ရန်'),
                      onBack:
                          editingLoading || wizard.step == PublishStep.category
                          ? _exit
                          : () => _goBack(schema: schema),
                      stepLabel: editingLoading
                          ? ''
                          : '${stepIndex + 1} / ${steps.length}',
                    ),
                    if (!editingLoading)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 2, 18, 4),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: _StepProgress(
                              current: stepIndex + 1,
                              total: steps.length,
                              label: context.tr(
                                'Listing progress',
                                'ကြော်ငြာတင်ခြင်း အဆင့်များ',
                              ),
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _scroll,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(
                          16,
                          12,
                          16,
                          media.padding.bottom +
                              (keyboardOpen ? 96 : (hasStatus ? 400 : 170)),
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (!editing &&
                                    !busy &&
                                    pending != null &&
                                    pending.isNotEmpty) ...[
                                  GlassSecondaryButton(
                                    label: context.tr(
                                      'Check last submission',
                                      'နောက်ဆုံးတင်ထားမှု စစ်ရန်',
                                    ),
                                    icon: LucideIcons.cloudSync,
                                    onPressed: offline
                                        ? null
                                        : () => ref
                                              .read(publishProvider.notifier)
                                              .resume(pending),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                if (offline) ...[
                                  GlassBanner(
                                    offline: true,
                                    tone: GlassBannerTone.warning,
                                    message: context.tr(
                                      'Offline · Keep this form open and submit when connected.',
                                      'အင်တာနက်ရမှ တင်နိုင်ပါမည်။',
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                AbsorbPointer(
                                  absorbing: busy,
                                  child: AnimatedSwitcher(
                                    duration: reduced
                                        ? Duration.zero
                                        : const Duration(milliseconds: 220),
                                    switchInCurve: Curves.easeOutCubic,
                                    switchOutCurve: Curves.easeInCubic,
                                    transitionBuilder: (child, animation) =>
                                        FadeTransition(
                                          opacity: animation,
                                          child: SlideTransition(
                                            position: Tween<Offset>(
                                              begin: const Offset(0.035, 0),
                                              end: Offset.zero,
                                            ).animate(animation),
                                            child: child,
                                          ),
                                        ),
                                    child: stepWidget,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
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
          ),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PublishDock(
                showStatus: hasStatus,
                showPrimary: showPrimary,
                primaryLabel: isPhotos
                    ? editing
                          ? context.tr('Save changes', 'သိမ်းမည်')
                          : context.tr('Publish', 'တင်မည်')
                    : context.tr('Continue', 'ဆက်သွားရန်'),
                primaryIcon: isPhotos
                    ? editing
                          ? LucideIcons.save
                          : LucideIcons.upload
                    : null,
                loading: uploading || savingEdit,
                onPrimary: primaryAction,
                showNav: showNav,
              ),
              if (showNav) const ActionBar(index: 2),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.onBack,
    required this.stepLabel,
  });
  final String title;
  final VoidCallback onBack;
  final String stepLabel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final myanmar = Localizations.localeOf(context).languageCode == 'my';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Row(
            children: [
              GlassIconButton(
                icon: LucideIcons.arrowLeft,
                semanticLabel: context.tr('Back', 'နောက်သို့'),
                onTap: onBack,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: myanmar ? 18 : 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: myanmar ? 0 : -0.5,
                    height: myanmar ? 1.6 : 1.2,
                  ),
                ),
              ),
              if (stepLabel.isNotEmpty) ...[
                const SizedBox(width: 8),
                _StepBadge(label: stepLabel),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StepBadge extends StatelessWidget {
  const _StepBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Frost(
      radius: 999,
      blur: 18,
      rim: palette.rim.toARGB32(),
      colors: palette.isDark
          ? const [Color(0xb3243654), Color(0x9917243d)]
          : const [Color(0xebffffff), Color(0xc7eef4ff)],
      shadowColor: palette.shadow,
      shadowBlur: 10,
      shadowOffset: const Offset(0, 3),
      highlight: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.brand,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: palette.ink,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress({
    required this.current,
    required this.total,
    required this.label,
  });

  final int current;
  final int total;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final active = LinearGradient(
      colors: [palette.authCtaStart, palette.authCtaEnd],
    );
    final track = palette.isDark
        ? const Color(0x26ffffff)
        : const Color(0x99ffffff);
    return Semantics(
      label: label,
      value: '$current/$total',
      child: ExcludeSemantics(
        child: Row(
          children: [
            for (var i = 1; i <= total; i++) ...[
              if (i > 1) const SizedBox(width: 6),
              Expanded(
                child: AnimatedContainer(
                  duration: reduced
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  height: 4,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    gradient: i <= current ? active : null,
                    color: i <= current ? null : track,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PublishDock extends StatelessWidget {
  const _PublishDock({
    required this.showStatus,
    required this.showPrimary,
    required this.primaryLabel,
    required this.primaryIcon,
    required this.loading,
    required this.onPrimary,
    required this.showNav,
  });

  final bool showStatus;
  final bool showPrimary;
  final String primaryLabel;
  final IconData? primaryIcon;
  final bool loading;
  final VoidCallback? onPrimary;
  final bool showNav;

  @override
  Widget build(BuildContext context) {
    if (!showStatus && !showPrimary) {
      return const SizedBox.shrink();
    }
    return SafeArea(
      top: false,
      bottom: !showNav,
      minimum: EdgeInsets.fromLTRB(16, 6, 16, showNav ? 8 : 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showStatus)
                Padding(
                  padding: EdgeInsets.only(bottom: showPrimary ? 10 : 0),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: SingleChildScrollView(child: const PublishStatus()),
                  ),
                ),
              if (showPrimary)
                SizedBox(
                  width: double.infinity,
                  child: PublishPrimaryButton(
                    label: primaryLabel,
                    onPressed: onPrimary,
                    loading: loading,
                    icon: primaryIcon,
                  ),
                ),
            ],
          ),
        ),
      ),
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
    final palette = AppPalette.of(context);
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
      return GlassBanner(
        tone: GlassBannerTone.error,
        message: messages.isNotEmpty
            ? messages.join('\n')
            : context.tr(
                'Upload failed. Check connection and retry.',
                'မတင်နိုင်ပါ။ ထပ်ကြိုးစားပါ။',
              ),
      );
    }
    if (state.isLoading || result?.status == 'upload') {
      final percent = ((result?.progress ?? 0) * 100).round();
      return GlassPanel(
        radius: 20,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(LucideIcons.cloudUpload, size: 18, color: palette.brand),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${context.tr('Uploading photos', 'ပုံများတင်နေသည်')}  $percent%',
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: result?.progress,
                minHeight: 6,
                backgroundColor: palette.line.withValues(alpha: 0.5),
                color: palette.brand,
              ),
            ),
          ],
        ),
      );
    }
    if (result == null || result.status == 'active') {
      return const SizedBox.shrink();
    }
    return GlassPanel(
      radius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (result.status == 'processing') ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                minHeight: 5,
                backgroundColor: palette.line.withValues(alpha: 0.5),
                color: palette.brand,
              ),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(LucideIcons.cloudSync, size: 22, color: palette.brand),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  result.message ??
                      (result.status == 'check'
                          ? context.tr(
                              'Could not verify status. Check again.',
                              'ထပ်မံစစ်ဆေးပါ',
                            )
                          : result.status ?? ''),
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 13.5,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
          if (result.status == 'failed' && result.id != null) ...[
            const SizedBox(height: 10),
            RepairImages(result.id!),
          ],
          if (result.status == 'failed' ||
              result.status == 'processing' ||
              result.status == 'check') ...[
            const SizedBox(height: 10),
            GlassSecondaryButton(
              label: result.status == 'failed'
                  ? context.tr('Retry publication', 'ပြန်တင်မည်')
                  : context.tr('Refresh status', 'အခြေအနေစစ်ရန်'),
              onPressed: result.id == null
                  ? null
                  : () => ref
                        .read(publishProvider.notifier)
                        .resume(result.id!, retry: result.status == 'failed'),
              minHeight: 44,
            ),
          ],
          const SizedBox(height: 8),
          GlassSecondaryButton(
            label: context.tr('My listings', 'ကျွန်ုပ်၏ကြော်ငြာများ'),
            onPressed: () => context.go('/my_listings'),
            minHeight: 44,
          ),
        ],
      ),
    );
  }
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
        final ok = await showGlassDialog(
          context: context,
          title: context.tr('Remove failed photo?', 'ပုံဖယ်မည်လား'),
          message: context.tr(
            'Remove this photo from the listing?',
            'ဤဓာတ်ပုံကို ကြော်ငြာမှ ဖယ်ရှားမည်လား။',
          ),
          confirmLabel: context.tr('Remove', 'ဖယ်ရန်'),
          cancelLabel: context.tr('Cancel', 'မလုပ်တော့ပါ'),
          destructive: true,
        );
        if (!mounted || !ok) return;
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (waiting || photos.isLoading) const LinearProgressIndicator(),
          if (photos.hasError)
            _StatusTextButton(
              label: context.tr(
                'Check connection · Retry',
                'လိုင်းစစ်ပြီး ပြန်ကြိုးစားပါ',
              ),
              onPressed: () =>
                  ref.invalidate(processingPhotosProvider(widget.id)),
            ),
          for (final photo in photos.value ?? <Fields>[])
            if (photo['status'] == 'failed')
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr('Failed photo', 'တင်မရသောပုံ'),
                        style: TextStyle(
                          color: AppPalette.of(context).ink,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: waiting
                          ? null
                          : tap(() => repair(delete: photo['id'])),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
          const SizedBox(height: 6),
          GlassSecondaryButton(
            label: context.tr('Add replacement photo', 'အစားထိုးပုံထည့်ရန်'),
            icon: LucideIcons.cloudUpload,
            onPressed: waiting ? null : tap(() => repair()),
            minHeight: 42,
          ),
        ],
      ),
    );
  }
}

class _StatusTextButton extends StatelessWidget {
  const _StatusTextButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: GlassTextButton(label: label, onPressed: onPressed),
  );
}
