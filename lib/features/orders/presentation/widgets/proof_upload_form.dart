import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/image_picker_service.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_banner.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_field.dart';
import '../../../../shared/widgets/glass/glass_list_row.dart';
import '../../../../shared/widgets/glass/glass_sheet.dart';
import '../../../profile/presentation/utils/profile_copy.dart';
import '../../application/controllers/orders_controller.dart';
import '../../domain/entities/order.dart';

class ProofFormState {
  const ProofFormState({
    this.seeded = false,
    this.paymentMethodId,
    this.transactionRef = '',
    this.paidAmount = '',
    this.image,
    this.localImageError,
  });

  final bool seeded;
  final int? paymentMethodId;
  final String transactionRef;
  final String paidAmount;
  final PickedImage? image;
  final String? localImageError;

  ProofFormState copyWith({
    bool? seeded,
    int? paymentMethodId,
    bool clearPaymentMethod = false,
    String? transactionRef,
    String? paidAmount,
    PickedImage? image,
    bool clearImage = false,
    String? localImageError,
    bool clearLocalImageError = false,
  }) => ProofFormState(
    seeded: seeded ?? this.seeded,
    paymentMethodId: clearPaymentMethod
        ? null
        : (paymentMethodId ?? this.paymentMethodId),
    transactionRef: transactionRef ?? this.transactionRef,
    paidAmount: paidAmount ?? this.paidAmount,
    image: clearImage ? null : (image ?? this.image),
    localImageError: clearLocalImageError
        ? null
        : (localImageError ?? this.localImageError),
  );
}

final proofFormProvider =
    NotifierProvider.autoDispose.family<ProofFormController, ProofFormState, String>(
      ProofFormController.new,
    );

class ProofFormController extends Notifier<ProofFormState> {
  ProofFormController(this.orderId);
  final String orderId;

  @override
  ProofFormState build() => const ProofFormState();

  void seed({
    required int? paymentMethodId,
    required String paidAmount,
  }) {
    if (state.seeded) return;
    state = ProofFormState(
      seeded: true,
      paymentMethodId: paymentMethodId,
      paidAmount: paidAmount,
    );
  }

  void setPaymentMethod(int? id) {
    state = state.copyWith(
      paymentMethodId: id,
      clearPaymentMethod: id == null,
    );
  }

  void setTransactionRef(String value) {
    state = state.copyWith(transactionRef: value);
  }

  void setPaidAmount(String value) {
    state = state.copyWith(paidAmount: value);
  }

  void setImage(PickedImage image) {
    state = state.copyWith(
      image: image,
      clearLocalImageError: true,
    );
  }

  void clearImage() {
    state = state.copyWith(
      clearImage: true,
      clearLocalImageError: true,
    );
  }

  void setImageError(String? code) {
    state = state.copyWith(
      localImageError: code,
      clearLocalImageError: code == null,
    );
  }

  void resetAfterSuccess() {
    state = ProofFormState(
      seeded: true,
      paymentMethodId: state.paymentMethodId,
      paidAmount: state.paidAmount,
    );
  }
}

class ProofUploadForm extends ConsumerStatefulWidget {
  const ProofUploadForm({super.key, required this.order});
  final Order order;

  @override
  ConsumerState<ProofUploadForm> createState() => _ProofUploadFormState();
}

class _ProofUploadFormState extends ConsumerState<ProofUploadForm> {
  late final TextEditingController _ref;
  late final TextEditingController _amount;

  @override
  void initState() {
    super.initState();
    final order = widget.order;
    final initialMethod = order.paymentMethods.isNotEmpty
        ? order.paymentMethods.first.id
        : null;
    _ref = TextEditingController();
    _amount = TextEditingController(text: order.amount.toString());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(proofFormProvider(order.id).notifier)
          .seed(
            paymentMethodId: initialMethod,
            paidAmount: order.amount.toString(),
          );
    });
  }

  @override
  void dispose() {
    _ref.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final source = await showGlassBottomSheet<ImageSource>(
      context: context,
      title: context.tr('Choose payment proof', 'ငွေပေးချေမှု အထောက်အထား ရွေးပါ'),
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
    final form = ref.read(proofFormProvider(widget.order.id).notifier);
    try {
      final picked = await ref
          .read(imagePickerServiceProvider)
          .pickImage(
            source: source,
            maxWidth: 1600,
            maxHeight: 1600,
            imageQuality: 85,
          );
      if (picked == null || !mounted) return;
      final validation = validatePickedImage(picked);
      if (validation != null) {
        form.setImageError(validation);
        return;
      }
      form.setImage(picked);
    } on ImagePickException catch (error) {
      if (mounted) form.setImageError(error.code);
    } catch (_) {
      if (mounted) form.setImageError('picker_failed');
    }
  }

  Future<void> _submit() async {
    final form = ref.read(proofFormProvider(widget.order.id));
    final result = await ref
        .read(orderDetailControllerProvider(widget.order.id).notifier)
        .submitProof(
          image:
              form.image ??
              PickedImage(name: '', bytes: Uint8List(0)),
          paymentMethodId: form.paymentMethodId,
          transactionRef: form.transactionRef,
          paidAmountInput: form.paidAmount,
        );
    if (result.success && mounted) {
      ref.read(proofFormProvider(widget.order.id).notifier).resetAfterSuccess();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final order = widget.order;
    final form = ref.watch(proofFormProvider(order.id));
    final action = ref.watch(orderActionProvider(order.id));
    final errors = action.fieldErrors;
    final imageError = form.localImageError ?? errors['image']?.first;
    final methods = order.paymentMethods;
    final selectedMethod = form.paymentMethodId ?? (methods.isNotEmpty ? methods.first.id : null);
    final busy = action.isPending('proof');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (methods.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassBanner(
              tone: GlassBannerTone.warning,
              message: context.tr(
                'No payment methods are available right now.',
                'ယခုအချိန်တွင် ငွေပေးချေမှုနည်းလမ်း မရှိသေးပါ။',
              ),
            ),
          )
        else
          GlassSelectField<int>(
            label: context.tr('Payment method', 'ငွေပေးချေမှုနည်းလမ်း'),
            value: selectedMethod ?? methods.first.id,
            choices: {for (final method in methods) method.id: method.name},
            onChanged: busy
                ? null
                : (value) => ref
                      .read(proofFormProvider(order.id).notifier)
                      .setPaymentMethod(value),
            errorText: errors['payment_method_id'] == null
                ? null
                : profileErrorText(
                    context,
                    errors['payment_method_id']!.first,
                  ),
          ),
        GlassField(
          label: context.tr('Transaction ID', 'ငွေလွှဲအမှတ်'),
          controller: _ref,
          hintText: '123456789',
          leadingIcon: LucideIcons.receiptText,
          maxLength: 100,
          enabled: !busy,
          onChanged: (value) => ref
              .read(proofFormProvider(order.id).notifier)
              .setTransactionRef(value),
          errorText: errors['transaction_ref'] == null
              ? null
              : profileErrorText(context, errors['transaction_ref']!.first),
        ),
        GlassField(
          label: context.tr('Paid amount (MMK)', 'ပေးချေသော ပမာဏ (MMK)'),
          controller: _amount,
          hintText: '2000',
          leadingIcon: LucideIcons.banknote,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: 9,
          enabled: !busy,
          onChanged: (value) => ref
              .read(proofFormProvider(order.id).notifier)
              .setPaidAmount(value),
          errorText: errors['paid_amount'] == null
              ? null
              : profileErrorText(context, errors['paid_amount']!.first),
        ),
        const SizedBox(height: 12),
        Text(
          context.tr('Payment proof image', 'ငွေပေးချေမှု အထောက်အထား ဓာတ်ပုံ'),
          style: TextStyle(
            color: palette.ink,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        if (form.image != null)
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(
                  form.image!.bytes,
                  width: 76,
                  height: 76,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 76,
                    height: 76,
                    color: palette.line,
                    alignment: Alignment.center,
                    child: Icon(
                      LucideIcons.image,
                      color: palette.muted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GlassSecondaryButton(
                      label: context.tr('Change image', 'ဓာတ်ပုံ ပြောင်းရန်'),
                      minHeight: 40,
                      onPressed: busy ? null : _pickImage,
                    ),
                    const SizedBox(height: 6),
                    GlassTextButton(
                      label: context.tr('Remove', 'ဖယ်ရှားရန်'),
                      color: palette.destructive,
                      onPressed: busy
                          ? null
                          : () => ref
                                .read(proofFormProvider(order.id).notifier)
                                .clearImage(),
                    ),
                  ],
                ),
              ),
            ],
          )
        else
          GlassSecondaryButton(
            label: context.tr('Choose proof image', 'အထောက်အထားပုံ ရွေးရန်'),
            icon: LucideIcons.upload,
            loading: false,
            onPressed: busy ? null : _pickImage,
          ),
        if (imageError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              profileErrorText(context, imageError),
              style: TextStyle(color: palette.authError, fontSize: 12.5),
            ),
          ),
        const SizedBox(height: 14),
        GlassPrimaryButton(
          label: context.tr('Send payment proof', 'ငွေပေးချေမှု အထောက်အထား ပို့ရန်'),
          auth: false,
          loading: busy,
          onPressed: busy ? null : _submit,
        ),
      ],
    );
  }
}
