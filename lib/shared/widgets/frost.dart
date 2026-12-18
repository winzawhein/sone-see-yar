import '../../core/services/taps.dart';

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

const ink = Color(0xff122039),
    blue = Color(0xff245aca),
    muted = Color(0xff52617b);

class Frost extends StatelessWidget {
  const Frost({
    super.key,
    required this.child,
    this.radius = 40,
    this.blur = 0,
    this.colors = const [Color(0xe5ffffff), Color(0x76ffffff)],
    this.rim = 0xbbffffff,
    this.shadow = true,
  });
  final Widget child;
  final double radius, blur;
  final List<Color> colors;
  final int rim;
  final bool shadow;
  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    final content = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        border: Border.all(color: Color(rim)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: child,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: shadow
            ? const [
                BoxShadow(
                  color: Color(0x16233560),
                  offset: Offset(0, 5),
                  blurRadius: 15,
                ),
              ]
            : null,
      ),
      child: blur == 0
          ? content
          : ClipRRect(
              borderRadius: r,
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: content,
              ),
            ),
    );
  }
}

class GlassBack extends StatelessWidget {
  const GlassBack({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 14),
    child: Center(
      child: Frost(
        child: SizedBox.square(
          dimension: 42,
          child: BackButton(
            onPressed: tap(() => Navigator.of(context).maybePop()),
          ),
        ),
      ),
    ),
  );
}

class FormLabel extends StatelessWidget {
  const FormLabel(this.label, {super.key, required this.child});
  final String label;
  final Widget child;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: ink,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          height: 1.7,
        ),
      ),
      const SizedBox(height: 5),
      Frost(
        radius: 15,
        rim: 0xeeffffff,
        colors: const [Color(0xf2ffffff), Color(0x85ffffff), Color(0xc9e7efff)],
        child: Theme(
          data: Theme.of(context).copyWith(
            inputDecorationTheme: const InputDecorationTheme(
              filled: false,
              border: InputBorder.none,
              contentPadding: EdgeInsets.all(13),
            ),
          ),
          child: child,
        ),
      ),
    ],
  );
}
