import '../../../auth/presentation/widgets/google_auth_button.dart';
import '../../../system/application/controllers/system_controller.dart';

import 'package:sone_see_yar/shared/widgets/thumbnail_size.dart';
import 'package:sone_see_yar/shared/widgets/language_picker.dart';

import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/image_picker_service.dart';
import '../../../../core/services/taps.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_chip.dart';
import '../../../../shared/widgets/glass/glass_dialog.dart';
import '../../../../shared/widgets/glass/glass_field.dart';
import '../../../../shared/widgets/glass/glass_list_row.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';
import '../../../../shared/widgets/glass/glass_sheet.dart';
import '../../../../shared/widgets/glass/glass_states.dart';
import '../../../../shared/widgets/glass/glass_toast.dart';
import '../../../../shared/widgets/glass/glass_toggle.dart';
import '../../../auth/application/controllers/current_user_controller.dart';
import '../../../auth/application/providers/auth_providers.dart';
import '../../../auth/data/models/region_tree_dto.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../../locations/application/services/listing_location_cache.dart';
import '../../../shop/application/controllers/shop_controller.dart';
import '../../application/controllers/profile_controller.dart';
import '../utils/profile_copy.dart';
import '../widgets/profile_shell.dart';
import '../widgets/account_verification.dart';
import '../../domain/entities/profile_overview.dart';

class ProfileSettingsPage extends ConsumerStatefulWidget {
  const ProfileSettingsPage({super.key});

  @override
  ConsumerState<ProfileSettingsPage> createState() =>
      _ProfileSettingsPageState();
}

class _ProfileSettingsPageState extends ConsumerState<ProfileSettingsPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _listingAddress = TextEditingController();
  final _deletePassword = TextEditingController();
  bool _seeded = false;
  bool _listingSeeded = false;
  bool _listingSeeding = false;
  bool _requestedUser = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(profileControllerProvider.notifier).clearFeedback();
      _seedListingPreferences();
      final user = ref.read(currentUserProvider).value;
      if (user != null) {
        _seed(user);
      } else if (!_requestedUser) {
        _requestedUser = true;
        ref.read(currentUserProvider.notifier).refresh();
      }
    });
  }

  void _seed(CurrentUser user) {
    _seeded = true;
    ref
        .read(profileSettingsFormProvider.notifier)
        .seedFromUser(user, force: true);
    _name.text = user.name;
    _email.text = user.pendingEmail ?? user.email ?? '';
  }

  Future<void> _seedListingPreferences({bool force = false}) async {
    if (!force && (_listingSeeded || _listingSeeding)) return;
    _listingSeeding = true;
    try {
      var user = ref.read(currentUserProvider).value;
      if (user == null) {
        try {
          user = (await ref.read(profileOverviewProvider.future)).user;
        } catch (_) {
          user = ref.read(currentUserProvider).value;
        }
      }
      if (user == null) return;
      var tree = ref.read(regionsTreeProvider).value ?? const <RegionNode>[];
      if (tree.isEmpty) {
        try {
          tree = await ref.read(regionsTreeProvider.future);
        } catch (_) {
          tree = const <RegionNode>[];
        }
      }
      if (!mounted) return;
      final match = findListingTownship(tree, id: user.listingTownshipId);
      _listingSeeded = true;
      ref
          .read(listingPreferencesFormProvider.notifier)
          .seedFromUser(user, location: match, force: true);
      _listingAddress.text = user.listingAddress ?? '';
    } finally {
      _listingSeeding = false;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _listingAddress.dispose();
    _deletePassword.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    ref.read(profileSettingsFormProvider.notifier).clearErrors();
    await ref.read(profileOverviewProvider.notifier).refresh();
    if (!mounted) return;
    final user = ref.read(currentUserProvider).value;
    if (user != null) _seed(user);
    ref.invalidate(shopControllerProvider);
    await _seedListingPreferences(force: true);
  }

  Future<void> _chooseAvatarSource() async {
    final source = await showGlassBottomSheet<ImageSource>(
      context: context,
      title: context.tr('Choose photo', 'ဓာတ်ပုံ ရွေးပါ'),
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
    await _pickAvatar(source);
  }

  Future<void> _pickAvatar(ImageSource source) async {
    ref.read(profileSettingsFormProvider.notifier).setFieldErrors(const {});
    try {
      final picked = await ref
          .read(imagePickerServiceProvider)
          .pickImage(
            source: source,
            maxWidth: 1200,
            maxHeight: 1200,
            imageQuality: 85,
          );
      if (picked == null || !mounted) return;
      final ok = await ref
          .read(profileControllerProvider.notifier)
          .uploadAvatar(picked);
      if (!ok && mounted) {
        final errors = ref.read(profileControllerProvider).fieldErrors;
        if (errors.isNotEmpty) {
          ref.read(profileSettingsFormProvider.notifier).setFieldErrors(errors);
        }
      }
    } on ImagePickException catch (error) {
      if (!mounted) return;
      ref.read(profileSettingsFormProvider.notifier).setFieldErrors({
        'image': [error.code],
      });
    } catch (_) {
      if (!mounted) return;
      ref.read(profileSettingsFormProvider.notifier).setFieldErrors({
        'image': ['picker_failed'],
      });
    }
  }

  Future<void> _saveProfile() async {
    final form = ref.read(profileSettingsFormProvider.notifier);
    final state = ref.read(profileSettingsFormProvider);
    final errors = form.validate();
    if (errors.isNotEmpty) return;
    final input = state.buildInput();
    if (input.isEmpty) return;
    form.setSaving(true);
    final ok = await ref
        .read(profileControllerProvider.notifier)
        .updateProfile(input);
    if (!mounted) return;
    if (ok) {
      final next = ref.read(profileSettingsFormProvider);
      form.markSaved(
        input,
        name: next.name,
        email: next.email,
        locale: next.locale,
      );
    } else {
      form.setSaving(false);
      final serverErrors = ref.read(profileControllerProvider).fieldErrors;
      if (serverErrors.isNotEmpty) form.setFieldErrors(serverErrors);
    }
  }

  List<RegionNode> _regionsValue() =>
      ref.read(regionsTreeProvider).value ?? const <RegionNode>[];

  Future<void> _saveListingPreferences() async {
    final formCtrl = ref.read(listingPreferencesFormProvider.notifier);
    final state = ref.read(listingPreferencesFormProvider);
    final errors = formCtrl.validate();
    if (errors.isNotEmpty || !state.isLocationDirty) return;
    final input = state.buildLocationInput();
    if (input.isEmpty) return;
    formCtrl.setSaving(true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final match = findListingTownship(_regionsValue(), id: state.townshipId);
    final preferences = state.buildPreferences(match);
    final ok = await ref
        .read(profileControllerProvider.notifier)
        .saveListingPreferences(input, prefill: preferences);
    if (!mounted) return;
    if (ok) {
      final message =
          ref.read(profileControllerProvider).message ??
          context.tr(
            'Listing preferences saved.',
            'ကြော်ငြာ တည်နေရာ သတ်မှတ်ချက် သိမ်းပြီးပါပြီ။',
          );
      formCtrl.markLocationSaved();
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/profile');
      }
      if (messenger != null) {
        showGlassToastOn(messenger, message, tone: GlassBannerTone.success);
      }
    } else {
      formCtrl.setSaving(false);
      final serverErrors = ref.read(profileControllerProvider).fieldErrors;
      if (serverErrors.isNotEmpty) formCtrl.setFieldErrors(serverErrors);
    }
  }

  Future<void> _setPhonePrivacy(bool phonePrivate) async {
    final formCtrl = ref.read(listingPreferencesFormProvider.notifier);
    final previous = ref.read(listingPreferencesFormProvider).phonePrivate;
    if (previous == phonePrivate) return;
    formCtrl.setPhonePrivate(phonePrivate);
    final ok = await ref
        .read(profileControllerProvider.notifier)
        .updatePhonePrivacy(phonePrivate);
    if (!mounted) return;
    if (ok) {
      formCtrl.markPhoneSaved();
    } else {
      formCtrl.setPhonePrivate(previous);
      final serverErrors = ref.read(profileControllerProvider).fieldErrors;
      if (serverErrors.isNotEmpty) formCtrl.setFieldErrors(serverErrors);
    }
  }

  void _clearListingLocation() {
    ref.read(listingPreferencesFormProvider.notifier).clearLocation();
    _listingAddress.clear();
  }

  Future<void> _logout({required bool all}) async {
    if (all) {
      final confirmed = await showGlassDialog(
        context: context,
        title: context.tr(
          'Log out from all devices?',
          'စက်အားလုံးမှ ထွက်မည်လား။',
        ),
        message: context.tr(
          'You will be signed out on every device.',
          'စက်အားလုံးမှ ထွက်ရမည်ဖြစ်ပါသည်။',
        ),
        confirmLabel: context.tr('Log out', 'ထွက်ရန်'),
        destructive: true,
      );
      if (!confirmed || !mounted) return;
    }
    await ref.read(profileControllerProvider.notifier).logout(all: all);
  }

  Future<void> _deleteAccount([String? token]) async {
    final password = _deletePassword.text;
    if (token == null && password.isEmpty) {
      ref.read(profileControllerProvider.notifier).deleteAccount(password);
      return;
    }
    final confirmed = await showGlassDialog(
      context: context,
      title: context.tr(
        'Delete account permanently?',
        'အကောင့်ကို အပြီးအပိုင် ဖျက်မည်လား။',
      ),
      message: context.tr(
        'Your account and personal data will be deleted. This cannot be undone. Your phone number can be used for a new account after 30 days.',
        'သင်၏အကောင့်နှင့် ကိုယ်ရေးအချက်အလက်များ ဖျက်ပစ်မည်ဖြစ်ပြီး ပြန်လည်ရယူ၍ မရနိုင်ပါ။ ဖုန်းနံပါတ်ကို ရက် ၃၀ ကြာပြီးနောက် အကောင့်အသစ်အတွက် ပြန်သုံးနိုင်ပါသည်။',
      ),
      confirmLabel: context.tr('Delete permanently', 'အပြီးအပိုင် ဖျက်ရန်'),
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final message = await ref
        .read(profileControllerProvider.notifier)
        .deleteAccount(password, confirmationToken: token);
    if (message == null || !mounted) return;
    _deletePassword.clear();
    ref.read(deleteAccountExpandedProvider.notifier).collapse();
    context.go('/home');
    showGlassToastOn(messenger, message, tone: GlassBannerTone.success);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.value;
    if (user != null && !_seeded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_seeded) _seed(user);
      });
    }
    final form = ref.watch(profileSettingsFormProvider);
    final listingForm = ref.watch(listingPreferencesFormProvider);
    final action = ref.watch(profileControllerProvider);
    final expanded = ref.watch(deleteAccountExpandedProvider);
    final shop = ref.watch(shopControllerProvider).value;
    final regions = ref.watch(regionsTreeProvider);
    final linking = action.isPending('google');
    final googleEnabled = ref.watch(
      authenticationConfigProvider.select((config) => config.googleEnabled),
    );
    final busy = action.isPending('update') || form.saving;
    final listingBusy =
        action.isPending('listing_preferences') || listingForm.saving;
    final phoneBusy = action.isPending('phone_privacy') || listingForm.saving;
    final hasListingLocation =
        listingForm.regionId != null ||
        listingForm.districtId != null ||
        listingForm.townshipId != null ||
        (listingForm.township ?? '').isNotEmpty ||
        listingForm.address.trim().isNotEmpty;
    if (user != null && !_listingSeeded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_listingSeeded) _seedListingPreferences();
      });
    }
    final regionsValue = regions.value;
    final needsLocationResolve =
        user != null &&
        _listingSeeded &&
        regionsValue != null &&
        listingForm.initialTownshipId != null &&
        listingForm.regionId == null &&
        !listingForm.isLocationDirty;
    if (needsLocationResolve) {
      final match = findListingTownship(
        regionsValue,
        id: listingForm.initialTownshipId,
      );
      if (match != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ref
                .read(listingPreferencesFormProvider.notifier)
                .resolveLocation(match);
          }
        });
      }
    }

    ref.listen<ProfileActionState>(profileControllerProvider, (previous, next) {
      if (!mounted) return;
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
          next.failure == null) {
        showGlassToast(context, message, tone: GlassBannerTone.success);
      }
    });

    Widget body;
    if (user == null && userAsync.isLoading) {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 128),
        children: const [GlassLoading(cards: 3, cardHeight: 150)],
      );
    } else if (user == null && userAsync.hasError) {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 128),
        children: [
          GlassErrorState(
            error: userAsync.error,
            message: context.tr(
              'Could not load your account.',
              'သင့်အကောင့်ကို မရယူနိုင်ပါ။',
            ),
            onRetry: () => ref.read(currentUserProvider.notifier).refresh(),
          ),
        ],
      );
    } else if (user == null) {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 128),
        children: const [GlassLoading(cards: 2, cardHeight: 120)],
      );
    } else {
      body = RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 130),
          children: [
            GlassPanel(
              radius: 24,
              blur: 22,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.tr('Profile details', 'ပရိုဖိုင် အချက်အလက်'),
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _AvatarRow(
                    user: user,
                    preview: action.avatarPreview,
                    uploading: action.isPending('avatar'),
                    onPick: _chooseAvatarSource,
                    error: form.fieldErrors['image']?.first,
                  ),
                  GlassField(
                    label: context.tr('Name', 'အမည်'),
                    controller: _name,
                    hintText: 'Ko Aung',
                    leadingIcon: LucideIcons.user,
                    maxLength: 100,
                    autofillHints: const [AutofillHints.name],
                    textCapitalization: TextCapitalization.words,
                    onChanged: (value) => ref
                        .read(profileSettingsFormProvider.notifier)
                        .setName(value),
                    errorText: form.fieldErrors['name'] == null
                        ? null
                        : profileErrorText(
                            context,
                            form.fieldErrors['name']!.first,
                          ),
                  ),
                  GlassField(
                    label: context.tr(
                      'Email (optional)',
                      'အီးမေးလ် (ရွေးချယ်နိုင်)',
                    ),
                    controller: _email,
                    hintText: 'you@example.com',
                    leadingIcon: LucideIcons.mail,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    onChanged: (value) => ref
                        .read(profileSettingsFormProvider.notifier)
                        .setEmail(value),
                    errorText: form.fieldErrors['email'] == null
                        ? null
                        : profileErrorText(
                            context,
                            form.fieldErrors['email']!.first,
                          ),
                  ),
                  LanguageRow(
                    save: (next) async {
                      await ref
                          .read(profileControllerProvider.notifier)
                          .updateLocale(next);
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    context.tr('Account type', 'အကောင့်အမျိုးအစား'),
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      GlassChip(
                        label: user.accountTypeLabel.isNotEmpty
                            ? user.accountTypeLabel
                            : user.isBusiness
                            ? context.tr('Business', 'လုပ်ငန်း')
                            : context.tr('Individual', 'တစ်ဦးချင်း'),
                        variant: user.isBusiness
                            ? GlassChipVariant.brand
                            : GlassChipVariant.glass,
                      ),
                    ],
                  ),
                  if (!user.isBusiness) ...[
                    const SizedBox(height: 8),
                    Text(
                      context.tr(
                        'Upgrading adds a shop profile and cannot be changed back.',
                        'အဆင့်မြှင့်ခြင်းသည် ဆိုင်ပရိုဖိုင် ထည့်ပေးပြီး ပြန်လျှော့၍ မရပါ။',
                      ),
                      style: TextStyle(
                        color: palette.muted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GlassSecondaryButton(
                      label: context.tr(
                        'Upgrade to business',
                        'လုပ်ငန်းအကောင့်သို့ အဆင့်မြှင့်ရန်',
                      ),
                      icon: LucideIcons.store,
                      onPressed: () => context.push('/profile/shop?upgrade=1'),
                    ),
                  ] else ...[
                    const SizedBox(height: 8),
                    Text(
                      context.tr(
                        'Business accounts cannot be changed back to an individual account.',
                        'လုပ်ငန်းအကောင့်ကို တစ်ဦးချင်းအကောင့်သို့ ပြန်ပြောင်း၍ မရပါ။',
                      ),
                      style: TextStyle(
                        color: palette.muted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  GlassPrimaryButton(
                    label: context.tr('Save', 'သိမ်းမည်'),
                    auth: false,
                    loading: busy,
                    onPressed: form.canSave && !busy && !linking
                        ? _saveProfile
                        : null,
                  ),
                  if (user.pendingEmail != null ||
                      (user.email != null && user.emailVerifiedAt == null))
                    AccountVerification(
                      email: user.pendingEmail ?? user.email!,
                      enabled:
                          !busy &&
                          form.email.trim() ==
                              (user.pendingEmail ?? user.email),
                    )
                  else if (user.emailVerifiedAt != null)
                    Text(
                      context.tr(
                        'Email verified',
                        'အီးမေးလ် အတည်ပြုပြီးပါပြီ',
                        '邮箱已验证',
                      ),
                    ),
                  if (user.googleLinked || googleEnabled) ...[
                    const SizedBox(height: 16),
                    if (user.googleLinked)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const GoogleMark(),
                        title: Text(
                          context.tr(
                            'Google account linked',
                            'Google အကောင့် ချိတ်ဆက်ပြီးပါပြီ',
                            '已关联 Google 账号',
                          ),
                        ),
                        trailing: Icon(
                          Icons.check_circle_outline,
                          color: palette.brand,
                        ),
                      )
                    else
                      GoogleAuthButton(
                        label: context.tr(
                          'Link Google account',
                          'Google အကောင့် ချိတ်ဆက်ရန်',
                          '关联 Google 账号',
                        ),
                        loading: linking,
                        onPressed: busy || action.pending.isNotEmpty
                            ? null
                            : () async {
                                FocusScope.of(context).unfocus();
                                final linked = await ref
                                    .read(profileControllerProvider.notifier)
                                    .linkGoogle();
                                if (linked && context.mounted) {
                                  showGlassToast(
                                    context,
                                    context.tr(
                                      'Google account linked successfully.',
                                      'Google အကောင့် ချိတ်ဆက်ပြီးပါပြီ။',
                                      'Google 账号关联成功。',
                                    ),
                                    tone: GlassBannerTone.success,
                                  );
                                }
                              },
                      ),
                  ],
                  if (user.phone?.isNotEmpty == true)
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        context.tr(
                          'Hide phone on profile',
                          'ပရိုဖိုင်တွင် ဖုန်းနံပါတ်ဖျောက်ရန်',
                          '隐藏个人主页电话',
                        ),
                      ),
                      subtitle: Text(
                        context.tr(
                          'Post contact numbers are separate.',
                          'ကြော်ငြာဖုန်းနံပါတ်ကို သီးခြားသတ်မှတ်နိုင်သည်။',
                          '帖子联系电话单独设置。',
                        ),
                      ),
                      value: user.profilePhonePrivate,
                      onChanged: busy
                          ? null
                          : (v) => tap(() {
                              ref
                                  .read(profileControllerProvider.notifier)
                                  .updateProfile(
                                    ProfileUpdateInput(profilePhonePrivate: v),
                                  );
                            })(),
                    ),
                ],
              ),
            ),
            if (!user.isBusiness) ...[
              const SizedBox(height: 14),
              GlassPanel(
                radius: 22,
                blur: 20,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          LucideIcons.smartphone,
                          size: 18,
                          color: palette.brand,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.tr(
                              'Phone number privacy',
                              'ဖုန်းနံပါတ် ကိုယ်ရေးလုံခြုံမှု',
                            ),
                            style: TextStyle(
                              color: palette.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr(
                                  'Show phone number on public listings',
                                  'အများမြင်ကြော်ငြာများတွင် ဖုန်းနံပါတ် ပြမည်',
                                ),
                                style: TextStyle(
                                  color: palette.ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                listingForm.phonePrivate
                                    ? context.tr(
                                        'Hidden — buyers can contact you by chat.',
                                        'ဖျောက်ထားသည် — ဝယ်သူများက Chat မှ ဆက်သွယ်နိုင်သည်။',
                                      )
                                    : context.tr(
                                        'Visible on your public listings.',
                                        'အများမြင်ကြော်ငြာများတွင် မြင်နိုင်သည်။',
                                      ),
                                style: TextStyle(
                                  color: palette.muted,
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            GlassToggle(
                              value: !listingForm.phonePrivate,
                              semanticLabel: context.tr(
                                'Show phone number on public listings',
                                'အများမြင်ကြော်ငြာများတွင် ဖုန်းနံပါတ် ပြမည်',
                              ),
                              onChanged:
                                  phoneBusy ||
                                      action.isBusy ||
                                      listingForm.saving
                                  ? null
                                  : (value) => _setPhonePrivacy(!value),
                            ),
                            if (action.isPending('phone_privacy'))
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 2,
                                  right: 18,
                                ),
                                child: SizedBox.square(
                                  dimension: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: palette.brand,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    if (listingForm.fieldErrors['listing_phone_private']
                        case final errors?) ...[
                      const SizedBox(height: 6),
                      Text(
                        profileErrorText(context, errors.first),
                        style: TextStyle(
                          color: palette.authError,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GlassPanel(
                radius: 22,
                blur: 20,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      context.tr(
                        'Listing location and privacy',
                        'ကြော်ငြာ တည်နေရာနှင့် ကိုယ်ရေးလုံခြုံမှု',
                      ),
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.tr(
                        'Used to fill in the location automatically when you post a listing.',
                        'ကြော်ငြာတင်ရာတွင် တည်နေရာကို အလိုအလျောက် ဖြည့်ရန် အသုံးပြုပါသည်။',
                      ),
                      style: TextStyle(
                        color: palette.muted,
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    regions.when(
                      loading: () => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                          context.tr(
                            'Loading locations…',
                            'တည်နေရာများ ရယူနေသည်…',
                          ),
                          style: TextStyle(
                            color: palette.muted,
                            fontSize: 12.5,
                          ),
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
                          if (region.id == listingForm.regionId) {
                            selectedRegion = region;
                            break;
                          }
                        }
                        final districts =
                            selectedRegion?.districts ?? const <DistrictNode>[];
                        DistrictNode? selectedDistrict;
                        for (final district in districts) {
                          if (district.id == listingForm.districtId) {
                            selectedDistrict = district;
                            break;
                          }
                        }
                        final townships =
                            selectedDistrict?.townships ??
                            const <TownshipNode>[];
                        final townshipIds = {
                          for (final township in townships)
                            township.slug: township.id,
                        };
                        final townshipExists = townships.any(
                          (township) => township.slug == listingForm.township,
                        );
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
                                for (final region in tree)
                                  region.id: region.name,
                              },
                              onChanged: listingBusy
                                  ? null
                                  : (value) {
                                      if (value == null) return;
                                      ref
                                          .read(
                                            listingPreferencesFormProvider
                                                .notifier,
                                          )
                                          .setRegion(
                                            value == -1 ? null : value,
                                          );
                                    },
                              topMargin: 0,
                            ),
                            GlassSelectField<int>(
                              label: context.tr('District', 'ခရိုင်'),
                              value: selectedDistrict?.id ?? -1,
                              choices: {
                                -1: context.tr('Choose…', 'ရွေးပါ…'),
                                for (final district in districts)
                                  district.id: district.name,
                              },
                              enabled: selectedRegion != null,
                              onChanged: listingBusy || selectedRegion == null
                                  ? null
                                  : (value) {
                                      if (value == null) return;
                                      ref
                                          .read(
                                            listingPreferencesFormProvider
                                                .notifier,
                                          )
                                          .setDistrict(
                                            value == -1 ? null : value,
                                          );
                                    },
                              topMargin: 10,
                            ),
                            GlassSelectField<String>(
                              label: context.tr('Township', 'မြို့နယ်'),
                              value: townshipExists
                                  ? listingForm.township!
                                  : '',
                              choices: {
                                '': context.tr('Choose…', 'ရွေးပါ…'),
                                for (final township in townships)
                                  township.slug: township.name,
                              },
                              enabled: selectedDistrict != null,
                              errorText:
                                  listingForm
                                          .fieldErrors['listing_township_id'] ==
                                      null
                                  ? null
                                  : profileErrorText(
                                      context,
                                      listingForm
                                          .fieldErrors['listing_township_id']!
                                          .first,
                                    ),
                              onChanged: listingBusy || selectedDistrict == null
                                  ? null
                                  : (value) {
                                      final cleared =
                                          value == null || value.isEmpty;
                                      ref
                                          .read(
                                            listingPreferencesFormProvider
                                                .notifier,
                                          )
                                          .setTownship(
                                            cleared ? null : value,
                                            townshipId: cleared
                                                ? null
                                                : townshipIds[value],
                                          );
                                    },
                              topMargin: 10,
                            ),
                          ],
                        );
                      },
                    ),
                    GlassField(
                      label: context.tr(
                        'Address (optional)',
                        'လိပ်စာ (မထည့်လည်းရ)',
                      ),
                      controller: _listingAddress,
                      leadingIcon: LucideIcons.mapPin,
                      maxLength: 255,
                      textCapitalization: TextCapitalization.sentences,
                      enabled: !listingBusy,
                      onChanged: (value) => ref
                          .read(listingPreferencesFormProvider.notifier)
                          .setAddress(value),
                      errorText:
                          listingForm.fieldErrors['listing_address'] == null
                          ? null
                          : profileErrorText(
                              context,
                              listingForm.fieldErrors['listing_address']!.first,
                            ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            context.tr(
                              'Keep the location and address private on my listings.',
                              'ကြော်ငြာများတွင် တည်နေရာနှင့် လိပ်စာကို ဖျောက်ထားမည်။',
                            ),
                            style: TextStyle(
                              color: palette.ink,
                              fontSize: 12.5,
                              height: 1.45,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GlassToggle(
                          value: listingForm.locationPrivate,
                          semanticLabel: context.tr(
                            'Keep the location and address private on my listings.',
                            'ကြော်ငြာများတွင် တည်နေရာနှင့် လိပ်စာကို ဖျောက်ထားမည်။',
                          ),
                          onChanged: listingBusy
                              ? null
                              : (value) => ref
                                    .read(
                                      listingPreferencesFormProvider.notifier,
                                    )
                                    .setLocationPrivate(value),
                        ),
                      ],
                    ),
                    if (listingForm.fieldErrors['listing_location_private']
                        case final errors?) ...[
                      const SizedBox(height: 6),
                      Text(
                        profileErrorText(context, errors.first),
                        style: TextStyle(
                          color: palette.authError,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                    if (hasListingLocation) ...[
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: GlassTextButton(
                          label: context.tr(
                            'Clear location',
                            'တည်နေရာ ရှင်းလင်းရန်',
                          ),
                          color: palette.destructive,
                          onPressed: listingBusy || action.isBusy
                              ? null
                              : _clearListingLocation,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    GlassPrimaryButton(
                      label: context.tr(
                        'Save location preferences',
                        'တည်နေရာ သတ်မှတ်ချက် သိမ်းမည်',
                      ),
                      auth: false,
                      loading: listingBusy,
                      onPressed:
                          listingForm.canSaveLocation &&
                              !listingBusy &&
                              !action.isBusy
                          ? _saveListingPreferences
                          : null,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            GlassPanel(
              radius: 22,
              blur: 20,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              child: Column(
                children: [
                  GlassListRow(
                    title: context.tr('Shop settings', 'ဆိုင် ဆက်တင်များ'),
                    subtitle: user.isBusiness
                        ? (shop?.name ??
                              context.tr('Create your shop', 'ဆိုင်ဖန်တီးရန်'))
                        : context.tr(
                            'Sell as a business? Upgrade to business',
                            'လုပ်ငန်းအဖြစ် ရောင်းချမလား။ လုပ်ငန်းအကောင့်သို့ အဆင့်မြှင့်ပါ',
                          ),
                    leading: const GlassIconTile(icon: LucideIcons.store),
                    showDivider: true,
                    onTap: () => context.push(
                      user.isBusiness
                          ? '/profile/shop'
                          : '/profile/shop?upgrade=1',
                    ),
                  ),
                  GlassListRow(
                    title: context.tr(
                      'Change phone number',
                      'ဖုန်းနံပါတ် ပြောင်းရန်',
                    ),
                    subtitle: user.phone,
                    leading: const GlassIconTile(icon: LucideIcons.smartphone),
                    showDivider: true,
                    onTap: () => context.push('/profile/settings/phone'),
                  ),
                  if (user.hasPassword)
                    GlassListRow(
                      title: context.tr(
                        'Change password',
                        'စကားဝှက် ပြောင်းရန်',
                      ),
                      leading: const GlassIconTile(
                        icon: LucideIcons.lockKeyhole,
                      ),
                      showDivider: true,
                      onTap: () => context.push('/profile/settings/password'),
                    ),
                  GlassListRow(
                    title: context.tr(
                      'Notification settings',
                      'အသိပေးချက် ဆက်တင်များ',
                    ),
                    subtitle: context.tr(
                      'News and promotions, inbox preferences',
                      'သတင်းများနှင့် ပရိုမိုးရှင်း၊ အသိပေးချက် ရွေးချယ်မှုများ',
                    ),
                    leading: const GlassIconTile(icon: LucideIcons.bellRing),
                    showDivider: true,
                    onTap: () => context.push('/alerts/settings'),
                  ),
                  GlassListRow(
                    title: context.tr('Devices', 'စက်များ'),
                    subtitle: context.tr(
                      'Manage signed-in devices',
                      'အကောင့်ဝင်ထားသော စက်များကို စီမံပါ',
                    ),
                    leading: const GlassIconTile(icon: LucideIcons.smartphone),
                    onTap: () => context.push('/profile/devices'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            GlassPanel(
              radius: 22,
              blur: 20,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.tr('Account session', 'အကောင့် အသုံးပြုမှု'),
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr(
                      'Sign out of this device when you are finished.',
                      'အသုံးပြုပြီးပါက ဤစက်မှ ထွက်ရန်။',
                    ),
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GlassSecondaryButton(
                    label: context.tr('Log out', 'ထွက်ရန်'),
                    icon: LucideIcons.logOut,
                    loading: action.isPending('logout'),
                    onPressed: action.isPending('logout')
                        ? null
                        : () => _logout(all: false),
                  ),
                  const SizedBox(height: 8),
                  GlassTextButton(
                    label: context.tr(
                      'Log out from all devices',
                      'စက်အားလုံးမှ ထွက်ရန်',
                    ),
                    color: palette.destructive,
                    onPressed: action.isPending('logout')
                        ? null
                        : () => _logout(all: true),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            GlassPanel(
              radius: 22,
              blur: 20,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        LucideIcons.triangleAlert,
                        size: 18,
                        color: palette.destructive,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          context.tr('Delete account', 'အကောင့်ဖျက်သိမ်းရန်'),
                          style: TextStyle(
                            color: palette.destructive,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr(
                      'Your account and personal data will be deleted. This cannot be undone. Your phone number can be used for a new account after 30 days.',
                      'သင်၏အကောင့်နှင့် ကိုယ်ရေးအချက်အလက်များ ဖျက်ပစ်မည်ဖြစ်ပြီး ပြန်လည်ရယူ၍ မရနိုင်ပါ။ ဖုန်းနံပါတ်ကို ရက် ၃၀ ကြာပြီးနောက် အကောင့်အသစ်အတွက် ပြန်သုံးနိုင်ပါသည်။',
                    ),
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                  if (!expanded)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: GlassTextButton(
                        label: context.tr(
                          'Delete account',
                          'အကောင့်ဖျက်သိမ်းရန်',
                        ),
                        color: palette.destructive,
                        onPressed: () => ref
                            .read(deleteAccountExpandedProvider.notifier)
                            .toggle(),
                      ),
                    )
                  else ...[
                    const SizedBox(height: 8),
                    AccountVerification(
                      email: user.email ?? '',
                      onDelete: _deleteAccount,
                      enabled: !action.isPending('delete'),
                    ),
                    if (user.hasPassword)
                      GlassPasswordField(
                        label: context.tr('Current password', 'လက်ရှိစကားဝှက်'),
                        visibilityKey: 'delete_account_password',
                        controller: _deletePassword,
                        autofillHints: const [AutofillHints.password],
                        errorText: action.fieldErrors['password'] == null
                            ? null
                            : profileErrorText(
                                context,
                                action.fieldErrors['password']!.first,
                              ),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: GlassSecondaryButton(
                            label: context.tr('Cancel', 'ပယ်ဖျက်'),
                            onPressed: action.isPending('delete')
                                ? null
                                : () {
                                    _deletePassword.clear();
                                    ref
                                        .read(
                                          deleteAccountExpandedProvider
                                              .notifier,
                                        )
                                        .collapse();
                                  },
                          ),
                        ),
                        if (user.hasPassword) const SizedBox(width: 10),
                        if (user.hasPassword)
                          Expanded(
                            child: GlassPrimaryButton(
                              label: context.tr(
                                'Delete permanently',
                                'အပြီးအပိုင် ဖျက်ရန်',
                              ),
                              destructive: true,
                              loading: action.isPending('delete'),
                              onPressed: action.isPending('delete')
                                  ? null
                                  : _deleteAccount,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    return ProfileSubPageScaffold(
      title: context.tr('Settings', 'ဆက်တင်များ'),
      child: ProfileContentWidth(child: body),
    );
  }
}

class _AvatarRow extends StatelessWidget {
  const _AvatarRow({
    required this.user,
    required this.preview,
    required this.uploading,
    required this.onPick,
    this.error,
  });

  final CurrentUser user;
  final Uint8List? preview;
  final bool uploading;
  final VoidCallback onPick;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final avatar = user.avatar;
    final url = avatar?.medium ?? avatar?.thumb;
    final initial = user.name.trim().isEmpty
        ? '?'
        : user.name.trim()[0].toUpperCase();
    final fallback = Container(
      color: palette.isDark ? const Color(0xff24344d) : const Color(0xffe2edff),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: palette.brand,
          fontSize: 24,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    Widget image;
    if (preview != null) {
      image = Image.memory(preview!, fit: BoxFit.cover);
    } else if (url != null) {
      image = CachedNetworkImage(
        memCacheWidth: thumbnailWidth(context, 64),
        imageUrl: url,
        fit: BoxFit.cover,
        errorListener: (_) {},
        errorWidget: (_, _, _) => fallback,
      );
    } else {
      image = fallback;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Semantics(
                image: true,
                label: 'Profile photo of ${user.name}',
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    ClipOval(
                      child: SizedBox.square(dimension: 64, child: image),
                    ),
                    if (uploading)
                      Container(
                        width: 64,
                        height: 64,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0x66000000),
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
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: GlassSecondaryButton(
                    label: context.tr('Change photo', 'ဓာတ်ပုံ ပြောင်းရန်'),
                    icon: LucideIcons.camera,
                    minHeight: 42,
                    loading: uploading,
                    onPressed: uploading ? null : tap(onPick),
                  ),
                ),
              ),
            ],
          ),
          if (error != null && error!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                profileErrorText(context, error),
                style: TextStyle(color: palette.authError, fontSize: 12.5),
              ),
            ),
        ],
      ),
    );
  }
}
