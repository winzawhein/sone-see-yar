import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/validators/phone.dart';
import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_field.dart';

class PhoneField extends StatelessWidget {
  const PhoneField({
    super.key,
    required this.controller,
    this.focusNode,
    this.errorText,
    this.helperText,
    this.enabled = true,
    this.autofocus = false,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.onChanged,
    this.topMargin = 14,
    this.label,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? errorText;
  final String? helperText;
  final bool enabled;
  final bool autofocus;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final double topMargin;
  final String? label;

  @override
  Widget build(BuildContext context) => GlassField(
    label: label ?? context.tr('Mobile number', 'ဖုန်းနံပါတ်', '手机号'),
    controller: controller,
    focusNode: focusNode,
    hintText: '000 000 000',
    leadingIcon: LucideIcons.smartphone,
    prefixText: '09',
    keyboardType: TextInputType.phone,
    inputFormatters: const [MyanmarPhoneInputFormatter()],
    autofillHints: const [AutofillHints.telephoneNumber],
    textInputAction: textInputAction,
    onSubmitted: onSubmitted,
    onChanged: onChanged,
    errorText: errorText,
    helperText: helperText,
    enabled: enabled,
    autofocus: autofocus,
    topMargin: topMargin,
  );
}
