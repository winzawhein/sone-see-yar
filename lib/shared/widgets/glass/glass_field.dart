import 'package:sone_see_yar/core/services/taps.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../features/auth/application/controllers/password_visibility_controller.dart';
import '../../../l10n/strings.dart';
import '../frost.dart';

class GlassField extends ConsumerStatefulWidget {
  const GlassField({
    super.key,
    required this.label,
    this.controller,
    this.focusNode,
    this.hintText,
    this.leadingIcon,
    this.prefixText,
    this.suffix,
    this.obscureText = false,
    this.keyboardType,
    this.inputFormatters,
    this.autofillHints,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.errorText,
    this.helperText,
    this.enabled = true,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.textAlign = TextAlign.start,
    this.textStyle,
    this.autofocus = false,
    this.textCapitalization = TextCapitalization.none,
    this.topMargin = 14,
    this.semanticLabel,
    this.onTap,
  });

  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final IconData? leadingIcon;
  final String? prefixText;
  final Widget? suffix;
  final bool obscureText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final String? errorText;
  final String? helperText;
  final bool enabled;
  final int maxLines;
  final int? minLines;
  final int? maxLength;
  final TextAlign textAlign;
  final TextStyle? textStyle;
  final bool autofocus;
  final TextCapitalization textCapitalization;
  final double topMargin;
  final String? semanticLabel;
  final VoidCallback? onTap;

  @override
  ConsumerState<GlassField> createState() => _GlassFieldState();
}

class _GlassFieldState extends ConsumerState<GlassField> {
  FocusNode? _ownedFocus;
  FocusNode get _focus => widget.focusNode ?? (_ownedFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant GlassField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldFocus = oldWidget.focusNode ?? _ownedFocus;
    if (oldFocus != _focus) {
      oldFocus?.removeListener(_onFocusChanged);
      _focus.addListener(_onFocusChanged);
    }
  }

  @override
  void dispose() {
    final focus = widget.focusNode ?? _ownedFocus;
    focus?.removeListener(_onFocusChanged);
    _ownedFocus?.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    // AnimatedBuilder rebuilds from the FocusNode directly.
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final focusColor = palette.isDark
        ? palette.authAccent
        : const Color(0xff4e83ff);
    return Padding(
      padding: EdgeInsets.only(top: widget.topMargin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.label,
            style: TextStyle(
              color: palette.ink,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: Localizations.localeOf(context).languageCode == 'my'
                  ? 1.8
                  : 1.4,
            ),
          ),
          const SizedBox(height: 6),
          AnimatedBuilder(
            animation: _focus,
            builder: (context, _) {
              final focused = _focus.hasFocus;
              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: focused
                      ? [
                          BoxShadow(
                            color: focusColor.withValues(alpha: 0.22),
                            blurRadius: 12,
                            spreadRadius: 0.5,
                          ),
                        ]
                      : null,
                ),
                child: Frost(
                  radius: 16,
                  blur: 20,
                  rim:
                      (focused
                              ? focusColor
                              : widget.errorText != null
                              ? palette.authError
                              : palette.authBorder)
                          .toARGB32(),
                  colors: [palette.authPaper, palette.authPaper],
                  shadow: false,
                  highlight: true,
                  child: Opacity(
                    opacity: widget.enabled ? 1 : 0.55,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 51),
                      padding: const EdgeInsets.symmetric(horizontal: 13),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: focused
                            ? Border.all(color: focusColor, width: 1.6)
                            : null,
                      ),
                      child: Semantics(
                        label: widget.semanticLabel ?? widget.label,
                        child: Row(
                          crossAxisAlignment: widget.maxLines > 1
                              ? CrossAxisAlignment.start
                              : CrossAxisAlignment.center,
                          children: [
                            if (widget.leadingIcon != null) ...[
                              Padding(
                                padding: EdgeInsets.only(
                                  top: widget.maxLines > 1 ? 14 : 0,
                                ),
                                child: Icon(
                                  widget.leadingIcon,
                                  size: 19,
                                  color: palette.authHint,
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
                            if (widget.prefixText != null) ...[
                              Text(
                                widget.prefixText!,
                                style: TextStyle(
                                  color: palette.authHint,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 24,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                ),
                                color: const Color(0x5c8297b8),
                              ),
                            ],
                            Expanded(
                              child: TextField(
                                controller: widget.controller,
                                focusNode: _focus,
                                enabled: widget.enabled,
                                obscureText: widget.obscureText,
                                keyboardType: widget.keyboardType,
                                inputFormatters: widget.inputFormatters,
                                autofillHints: widget.autofillHints,
                                textInputAction: widget.textInputAction,
                                onSubmitted: widget.onSubmitted,
                                onChanged: widget.onChanged,
                                onTap: widget.onTap,
                                maxLines: widget.obscureText
                                    ? 1
                                    : widget.maxLines,
                                minLines: widget.obscureText
                                    ? 1
                                    : widget.minLines,
                                maxLength: widget.maxLength,
                                textAlign: widget.textAlign,
                                textAlignVertical: TextAlignVertical.center,
                                autofocus: widget.autofocus,
                                textCapitalization: widget.textCapitalization,
                                style:
                                    widget.textStyle ??
                                    TextStyle(
                                      color: palette.ink,
                                      fontSize: 16,
                                      height: 1.35,
                                    ),
                                cursorColor: palette.authAccent,
                                decoration: InputDecoration(
                                  counterText: '',
                                  isCollapsed: true,
                                  border: InputBorder.none,
                                  filled: false,
                                  hintText: widget.hintText,
                                  hintStyle: TextStyle(
                                    color: palette.authHint.withValues(
                                      alpha: 0.65,
                                    ),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w400,
                                  ),
                                  contentPadding: EdgeInsets.symmetric(
                                    vertical: widget.maxLines > 1 ? 13 : 15,
                                  ),
                                ),
                              ),
                            ),
                            if (widget.suffix != null) ...[
                              const SizedBox(width: 4),
                              widget.suffix!,
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          if (widget.errorText != null && widget.errorText!.isNotEmpty)
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  widget.errorText!,
                  style: TextStyle(
                    color: palette.authError,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
            )
          else if (widget.helperText != null && widget.helperText!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                widget.helperText!,
                style: TextStyle(
                  color: palette.authHint,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class GlassSelectField<T> extends StatelessWidget {
  const GlassSelectField({
    super.key,
    required this.label,
    required this.value,
    required this.choices,
    required this.onChanged,
    this.enabled = true,
    this.errorText,
    this.topMargin = 14,
  });

  final String label;
  final T value;
  final Map<T, String> choices;
  final ValueChanged<T?>? onChanged;
  final bool enabled;
  final String? errorText;
  final double topMargin;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final active = enabled && onChanged != null;
    return Padding(
      padding: EdgeInsets.only(top: topMargin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: TextStyle(
              color: palette.ink,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: Localizations.localeOf(context).languageCode == 'my'
                  ? 1.8
                  : 1.4,
            ),
          ),
          const SizedBox(height: 6),
          Opacity(
            opacity: active ? 1 : 0.55,
            child: Semantics(
              label: label,
              child: Frost(
                radius: 16,
                blur: 20,
                rim:
                    (errorText != null ? palette.authError : palette.authBorder)
                        .toARGB32(),
                colors: [palette.authPaper, palette.authPaper],
                shadow: false,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 51),
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<T>(
                      value: value,
                      isExpanded: true,
                      isDense: true,
                      icon: Icon(
                        LucideIcons.chevronDown,
                        size: 19,
                        color: palette.authHint,
                      ),
                      dropdownColor: palette.bg,
                      borderRadius: BorderRadius.circular(16),
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                      items: [
                        for (final entry in choices.entries)
                          DropdownMenuItem<T>(
                            value: entry.key,
                            child: Text(
                              entry.value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: active ? onChanged : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (errorText != null && errorText!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                errorText!,
                style: TextStyle(color: palette.authError, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}

class GlassPasswordField extends ConsumerWidget {
  const GlassPasswordField({
    super.key,
    required this.label,
    required this.visibilityKey,
    this.controller,
    this.focusNode,
    this.hintText,
    this.autofillHints,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.errorText,
    this.helperText,
    this.enabled = true,
    this.topMargin = 14,
  });

  final String label;
  final String visibilityKey;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final String? errorText;
  final String? helperText;
  final bool enabled;
  final double topMargin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final visible = ref.watch(
      passwordVisibilityProvider.select(
        (state) => state[visibilityKey] ?? false,
      ),
    );
    final showLabel = context.tr('Show password', 'စကားဝှက်ပြပါ');
    final hideLabel = context.tr('Hide password', 'စကားဝှက်ဖျောက်ပါ');
    return GlassField(
      label: label,
      controller: controller,
      focusNode: focusNode,
      hintText: hintText ?? '••••••••',
      leadingIcon: LucideIcons.lockKeyhole,
      obscureText: !visible,
      keyboardType: TextInputType.visiblePassword,
      autofillHints: autofillHints ?? const [AutofillHints.password],
      textInputAction: textInputAction ?? TextInputAction.done,
      onSubmitted: onSubmitted,
      onChanged: onChanged,
      errorText: errorText,
      helperText: helperText,
      enabled: enabled,
      topMargin: topMargin,
      suffix: Semantics(
        button: true,
        label: visible ? hideLabel : showLabel,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled
              ? tap(
                  () => ref
                      .read(passwordVisibilityProvider.notifier)
                      .toggle(visibilityKey),
                )
              : null,
          child: SizedBox(
            width: 38,
            height: 44,
            child: Icon(
              visible ? LucideIcons.eyeOff : LucideIcons.eye,
              size: 19,
              color: palette.authHint,
            ),
          ),
        ),
      ),
    );
  }
}
