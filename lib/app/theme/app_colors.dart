import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xff245aca);
  static const ink = Color(0xff111c34);
  static const background = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xfff3f7ff),
      Color(0xffdfedff),
      Color(0xffeeebff),
      Color(0xfff3f7ff),
    ],
  );
}

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.isDark,
    required this.bg,
    required this.outer,
    required this.ink,
    required this.muted,
    required this.brand,
    required this.soft,
    required this.line,
    required this.rim,
    required this.shadow,
    required this.activePill,
    required this.destructive,
    required this.destructiveSoft,
    required this.warning,
    required this.warningBg,
    required this.success,
    required this.successBg,
    required this.ice,
    required this.ctaGradient,
    required this.authAccent,
    required this.authPaper,
    required this.authBorder,
    required this.authHint,
    required this.authError,
    required this.authCtaStart,
    required this.authCtaEnd,
    required this.authBackground,
    required this.authRadialOne,
    required this.authRadialTwo,
    required this.authWave,
    required this.authWaveStrokeA,
    required this.authWaveStrokeB,
  });

  final bool isDark;
  final Color bg;
  final Color outer;
  final Color ink;
  final Color muted;
  final Color brand;
  final Color soft;
  final Color line;
  final Color rim;
  final Color shadow;
  final Color activePill;
  final Color destructive;
  final Color destructiveSoft;
  final Color warning;
  final Color warningBg;
  final Color success;
  final Color successBg;
  final List<Color> ice;
  final List<Color> ctaGradient;

  final Color authAccent;
  final Color authPaper;
  final Color authBorder;
  final Color authHint;
  final Color authError;
  final Color authCtaStart;
  final Color authCtaEnd;
  final List<Color> authBackground;
  final Color authRadialOne;
  final Color authRadialTwo;
  final List<Color> authWave;
  final Color authWaveStrokeA;
  final Color authWaveStrokeB;

  static const light = AppPalette(
    isDark: false,
    bg: Color(0xfff3f7ff),
    outer: Color(0xffd7e1ee),
    ink: Color(0xff111c34),
    muted: Color(0xff52617b),
    brand: Color(0xff245aca),
    soft: Color(0x91ffffff),
    line: Color(0xffcfd9ed),
    rim: Color(0xeeffffff),
    shadow: Color(0x12233d75),
    activePill: Color(0x24688fff),
    destructive: Color(0xffd6455d),
    destructiveSoft: Color(0xfffdecef),
    warning: Color(0xffa86b00),
    warningBg: Color(0xfffff4d6),
    success: Color(0xff13795b),
    successBg: Color(0xffe2f6ee),
    ice: [Color(0xf2ffffff), Color(0x85ffffff), Color(0xc9e7efff)],
    ctaGradient: [Color(0xff50baff), Color(0xff355eea), Color(0xff684deb)],
    authAccent: Color(0xff214dcc),
    authPaper: Color(0x94ffffff),
    authBorder: Color(0xeeffffff),
    authHint: Color(0xff405675),
    authError: Color(0xffa51935),
    authCtaStart: Color(0xff1761e7),
    authCtaEnd: Color(0xff394be1),
    authBackground: [Color(0xffe2f3ff), Color(0xfff2f4ff), Color(0xffe3edff)],
    authRadialOne: Color(0xffacbbff),
    authRadialTwo: Color(0xff96dcff),
    authWave: [Color(0x0d3784ff), Color(0x8c4184ff), Color(0xa3f3fdff)],
    authWaveStrokeA: Color(0x94ffffff),
    authWaveStrokeB: Color(0xb0ffffff),
  );

  static const dark = AppPalette(
    isDark: true,
    bg: Color(0xff0e1626),
    outer: Color(0xff09141b),
    ink: Color(0xfff5ffff),
    muted: Color(0xffadbEC6),
    brand: Color(0xff92caff),
    soft: Color(0x10ffffff),
    line: Color(0xff29414c),
    rim: Color(0x30ffffff),
    shadow: Color(0x33000000),
    activePill: Color(0x1f92caff),
    destructive: Color(0xffd6455d),
    destructiveSoft: Color(0xff3b1a22),
    warning: Color(0xffffd58a),
    warningBg: Color(0xff4a3a16),
    success: Color(0xff7be0be),
    successBg: Color(0xff163d32),
    ice: [Color(0xbd344663), Color(0xa6202c41)],
    ctaGradient: [Color(0xff50baff), Color(0xff355eea), Color(0xff684deb)],
    authAccent: Color(0xffaccaff),
    authPaper: Color(0xd910213c),
    authBorder: Color(0x36ffffff),
    authHint: Color(0xffc5d5eb),
    authError: Color(0xffffbaba),
    authCtaStart: Color(0xff1761e7),
    authCtaEnd: Color(0xff394be1),
    authBackground: [Color(0xff091528), Color(0xff0b1a31), Color(0xff0d1e38)],
    authRadialOne: Color(0xff413792),
    authRadialTwo: Color(0xff175089),
    authWave: [Color(0x0d3784ff), Color(0x664184ff), Color(0x66f3fdff)],
    authWaveStrokeA: Color(0x4dffffff),
    authWaveStrokeB: Color(0x66ffffff),
  );

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ?? light;

  @override
  AppPalette copyWith({
    bool? isDark,
    Color? bg,
    Color? outer,
    Color? ink,
    Color? muted,
    Color? brand,
    Color? soft,
    Color? line,
    Color? rim,
    Color? shadow,
    Color? activePill,
    Color? destructive,
    Color? destructiveSoft,
    Color? warning,
    Color? warningBg,
    Color? success,
    Color? successBg,
    List<Color>? ice,
    List<Color>? ctaGradient,
    Color? authAccent,
    Color? authPaper,
    Color? authBorder,
    Color? authHint,
    Color? authError,
    Color? authCtaStart,
    Color? authCtaEnd,
    List<Color>? authBackground,
    Color? authRadialOne,
    Color? authRadialTwo,
    List<Color>? authWave,
    Color? authWaveStrokeA,
    Color? authWaveStrokeB,
  }) => AppPalette(
    isDark: isDark ?? this.isDark,
    bg: bg ?? this.bg,
    outer: outer ?? this.outer,
    ink: ink ?? this.ink,
    muted: muted ?? this.muted,
    brand: brand ?? this.brand,
    soft: soft ?? this.soft,
    line: line ?? this.line,
    rim: rim ?? this.rim,
    shadow: shadow ?? this.shadow,
    activePill: activePill ?? this.activePill,
    destructive: destructive ?? this.destructive,
    destructiveSoft: destructiveSoft ?? this.destructiveSoft,
    warning: warning ?? this.warning,
    warningBg: warningBg ?? this.warningBg,
    success: success ?? this.success,
    successBg: successBg ?? this.successBg,
    ice: ice ?? this.ice,
    ctaGradient: ctaGradient ?? this.ctaGradient,
    authAccent: authAccent ?? this.authAccent,
    authPaper: authPaper ?? this.authPaper,
    authBorder: authBorder ?? this.authBorder,
    authHint: authHint ?? this.authHint,
    authError: authError ?? this.authError,
    authCtaStart: authCtaStart ?? this.authCtaStart,
    authCtaEnd: authCtaEnd ?? this.authCtaEnd,
    authBackground: authBackground ?? this.authBackground,
    authRadialOne: authRadialOne ?? this.authRadialOne,
    authRadialTwo: authRadialTwo ?? this.authRadialTwo,
    authWave: authWave ?? this.authWave,
    authWaveStrokeA: authWaveStrokeA ?? this.authWaveStrokeA,
    authWaveStrokeB: authWaveStrokeB ?? this.authWaveStrokeB,
  );

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    List<Color> list(List<Color> a, List<Color> b) => [
      for (var i = 0; i < a.length && i < b.length; i++)
        Color.lerp(a[i], b[i], t) ?? a[i],
    ];
    return AppPalette(
      isDark: t < .5 ? isDark : other.isDark,
      bg: c(bg, other.bg),
      outer: c(outer, other.outer),
      ink: c(ink, other.ink),
      muted: c(muted, other.muted),
      brand: c(brand, other.brand),
      soft: c(soft, other.soft),
      line: c(line, other.line),
      rim: c(rim, other.rim),
      shadow: c(shadow, other.shadow),
      activePill: c(activePill, other.activePill),
      destructive: c(destructive, other.destructive),
      destructiveSoft: c(destructiveSoft, other.destructiveSoft),
      warning: c(warning, other.warning),
      warningBg: c(warningBg, other.warningBg),
      success: c(success, other.success),
      successBg: c(successBg, other.successBg),
      ice: list(ice, other.ice),
      ctaGradient: list(ctaGradient, other.ctaGradient),
      authAccent: c(authAccent, other.authAccent),
      authPaper: c(authPaper, other.authPaper),
      authBorder: c(authBorder, other.authBorder),
      authHint: c(authHint, other.authHint),
      authError: c(authError, other.authError),
      authCtaStart: c(authCtaStart, other.authCtaStart),
      authCtaEnd: c(authCtaEnd, other.authCtaEnd),
      authBackground: list(authBackground, other.authBackground),
      authRadialOne: c(authRadialOne, other.authRadialOne),
      authRadialTwo: c(authRadialTwo, other.authRadialTwo),
      authWave: list(authWave, other.authWave),
      authWaveStrokeA: c(authWaveStrokeA, other.authWaveStrokeA),
      authWaveStrokeB: c(authWaveStrokeB, other.authWaveStrokeB),
    );
  }
}
