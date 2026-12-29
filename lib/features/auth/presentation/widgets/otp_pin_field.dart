import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_field.dart';

class OtpPinField extends StatelessWidget {
  const OtpPinField({
    super.key,
    required this.controller,
    this.focusNode,
    this.errorText,
    this.helperText,
    this.enabled = true,
    this.onSubmitted,
    this.onChanged,
    this.topMargin = 14,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? errorText;
  final String? helperText;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final double topMargin;

  @override
  Widget build(BuildContext context) => GlassField(
    label: context.tr('6-digit code', 'ကုဒ် ၆ လုံး', '6 位验证码'),
    controller: controller,
    focusNode: focusNode,
    hintText: '000000',
    leadingIcon: LucideIcons.shieldCheck,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(6),
    ],
    autofillHints: const [AutofillHints.oneTimeCode],
    textInputAction: TextInputAction.done,
    onSubmitted: onSubmitted,
    onChanged: onChanged,
    errorText: errorText,
    helperText: helperText,
    enabled: enabled,
    textAlign: TextAlign.center,
    textStyle: const TextStyle(
      fontSize: 23,
      fontWeight: FontWeight.w600,
      letterSpacing: 9,
      height: 1.2,
    ),
    topMargin: topMargin,
  );
}
