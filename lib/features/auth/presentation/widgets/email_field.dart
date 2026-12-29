import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/glass/glass_field.dart';

class EmailField extends StatelessWidget {
  const EmailField({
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
    label: label ?? context.tr('Email', 'အီးမေးလ်', '邮箱'),
    controller: controller,
    focusNode: focusNode,
    hintText: 'you@example.com',
    leadingIcon: LucideIcons.mail,
    keyboardType: TextInputType.emailAddress,
    autofillHints: const [AutofillHints.email],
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
