import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/frost.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass/glass_panel.dart';

class AuthPanel extends StatelessWidget {
  const AuthPanel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final compact = size.height <= 740 || size.width <= 360;
    return GlassPanel(
      auth: true,
      radius: 30,
      blur: 30,
      padding: EdgeInsets.fromLTRB(
        compact ? 16 : 22,
        compact ? 19 : 25,
        compact ? 16 : 22,
        compact ? 14 : 21,
      ),
      child: child,
    );
  }
}

class AuthProgressBar extends StatelessWidget {
  const AuthProgressBar({
    super.key,
    required this.currentStep,
    required this.semanticLabel,
    this.totalSteps = 3,
  });

  final int currentStep;
  final int totalSteps;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      label: semanticLabel,
      value: '$currentStep/$totalSteps',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            children: [
              for (var i = 1; i <= totalSteps; i++) ...[
                if (i > 1) const SizedBox(width: 8),
                Expanded(
                  child: i <= currentStep
                      ? Container(
                          height: 6,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            gradient: LinearGradient(
                              colors: [
                                palette.authCtaStart,
                                palette.authCtaEnd,
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: palette.authCtaStart.withValues(alpha: .25),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                        )
                      : Frost(
                          radius: 99,
                          blur: 10,
                          rim: palette.authBorder.toARGB32(),
                          colors: [
                            palette.authPaper,
                            palette.authPaper,
                          ],
                          shadow: false,
                          child: const SizedBox(height: 6),
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class AuthHeading extends StatelessWidget {
  const AuthHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.aboveTitle,
  });

  final String title;
  final String? subtitle;
  final Widget? aboveTitle;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final compact =
        MediaQuery.sizeOf(context).height <= 740 ||
        MediaQuery.sizeOf(context).width <= 360;
    final myanmar = locale == 'my';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (aboveTitle != null) ...[aboveTitle!, const SizedBox(height: 12)],
        Text(
          title,
          style: TextStyle(
            color: palette.ink,
            fontSize: myanmar ? 22 : (compact ? 25 : 28),
            fontWeight: FontWeight.w700,
            height: myanmar ? 1.8 : 1.3,
            letterSpacing: myanmar ? 0 : -1.05,
          ),
        ),
        const SizedBox(height: 6),
        if (subtitle != null)
          Padding(
            padding: EdgeInsets.only(bottom: compact ? 12 : 20),
            child: Text(
              subtitle!,
              style: TextStyle(
                color: palette.authHint,
                fontSize: 14,
                height: 1.6,
              ),
            ),
          )
        else
          SizedBox(height: compact ? 10 : 14),
      ],
    );
  }
}

class AuthSwitchRow extends StatelessWidget {
  const AuthSwitchRow({
    super.key,
    required this.prompt,
    required this.actionLabel,
    required this.onAction,
  });

  final String prompt;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 2,
        runSpacing: 2,
        children: [
          Text(
            prompt,
            style: TextStyle(
              color: palette.ink,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          GlassTextButton(label: actionLabel, onPressed: onAction),
        ],
      ),
    );
  }
}
