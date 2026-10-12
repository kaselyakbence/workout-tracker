import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// Font family names, as declared in pubspec.yaml.
abstract final class AppFonts {
  static const ui = 'Manrope';
  static const mono = 'JetBrainsMono';
}

/// Named text styles from DESIGN_TOKENS "Typography", coloured for one mode.
///
/// Read via `context.text`. Sizes are logical pixels and scale with the
/// system font scale.
@immutable
class AppText extends ThemeExtension<AppText> {
  const AppText({
    required this.screenTitle,
    required this.detailTitle,
    required this.display,
    required this.sectionLabel,
    required this.cardTitle,
    required this.body,
    required this.bodyStrong,
    required this.secondary,
    required this.caption,
    required this.button,
    required this.stepperValue,
    required this.statValue,
    required this.timer,
    required this.mono,
  });

  factory AppText.from(AppTokens t) {
    TextStyle ui(double size, FontWeight w, Color c, {double ls = 0}) =>
        TextStyle(
          fontFamily: AppFonts.ui,
          fontSize: size,
          fontWeight: w,
          color: c,
          letterSpacing: ls * size,
          height: 1.3,
        );
    TextStyle mono(double size, Color c) => TextStyle(
      fontFamily: AppFonts.mono,
      fontSize: size,
      fontWeight: FontWeight.w500,
      color: c,
      height: 1.2,
    );
    return AppText(
      screenTitle: ui(24, FontWeight.w700, t.text, ls: -0.01),
      detailTitle: ui(22, FontWeight.w700, t.text, ls: -0.01),
      display: ui(34, FontWeight.w700, t.text, ls: -0.02),
      sectionLabel: ui(12, FontWeight.w700, t.muted, ls: 0.08),
      cardTitle: ui(17, FontWeight.w600, t.text),
      body: ui(15, FontWeight.w400, t.text),
      bodyStrong: ui(16, FontWeight.w600, t.text),
      secondary: ui(13, FontWeight.w400, t.muted),
      caption: ui(12, FontWeight.w500, t.muted),
      button: ui(16, FontWeight.w700, t.text),
      stepperValue: mono(44, t.text),
      statValue: mono(20, t.accentText),
      timer: mono(30, t.text),
      mono: mono(15, t.text),
    );
  }

  final TextStyle screenTitle;
  final TextStyle detailTitle;
  final TextStyle display;

  /// Uppercase section label ("DETAILS"). Callers upper-case the string.
  final TextStyle sectionLabel;
  final TextStyle cardTitle;
  final TextStyle body;
  final TextStyle bodyStrong;
  final TextStyle secondary;
  final TextStyle caption;
  final TextStyle button;
  final TextStyle stepperValue;
  final TextStyle statValue;
  final TextStyle timer;

  /// Mono body text: set rows, dates in chips, times.
  final TextStyle mono;

  @override
  AppText copyWith() => this;

  @override
  AppText lerp(AppText? other, double t) {
    if (other == null) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return AppText(
      screenTitle: l(screenTitle, other.screenTitle),
      detailTitle: l(detailTitle, other.detailTitle),
      display: l(display, other.display),
      sectionLabel: l(sectionLabel, other.sectionLabel),
      cardTitle: l(cardTitle, other.cardTitle),
      body: l(body, other.body),
      bodyStrong: l(bodyStrong, other.bodyStrong),
      secondary: l(secondary, other.secondary),
      caption: l(caption, other.caption),
      button: l(button, other.button),
      stepperValue: l(stepperValue, other.stepperValue),
      statValue: l(statValue, other.statValue),
      timer: l(timer, other.timer),
      mono: l(mono, other.mono),
    );
  }
}
