import 'package:flutter/material.dart';

import 'app_tokens.dart';

/// Font family names, as declared in pubspec.yaml.
abstract final class AppFonts {
  static const ui = 'Manrope';
  static const mono = 'JetBrainsMono';
}

const _manropeNormal = 1.366;
const _monoNormal = 1.32;

/// Named text styles taken from the wireframe markup, coloured for one
/// mode. Read via `context.text`.
///
/// Line heights match CSS `normal` (as in the wireframes) except where the
/// markup sets one; see `AppText.from`.
@immutable
class AppText extends ThemeExtension<AppText> {
  const AppText({
    required this.screenTitle,
    required this.detailTitle,
    required this.dialogTitle,
    required this.display,
    required this.sectionLabel,
    required this.tileTitle,
    required this.rowTitle,
    required this.body,
    required this.bodyMuted,
    required this.input,
    required this.secondary,
    required this.fieldLabel,
    required this.hint,
    required this.caption,
    required this.tag,
    required this.roundTitle,
    required this.chip,
    required this.button,
    required this.buttonSecondary,
    required this.buttonCompact,
    required this.buttonSmall,
    required this.stepperValue,
    required this.statValue,
    required this.timer,
    required this.mono,
    required this.drawerSection,
    required this.themeTag,
    required this.bodyStrong,
    required this.paragraph,
    required this.footnote,
    required this.smallNote,
    required this.fieldNote,
    required this.badge,
    required this.monoSet,
    required this.monoValue,
    required this.cardTitle,
    required this.monoSmall,
    required this.monoInput,
    required this.monoAxis,
    required this.statLarge,
    required this.inlineMuted,
    required this.sheetTitleLarge,
    required this.entryTitle,
    required this.heroTitle,
    required this.flowTitle,
    required this.routineTitle,
    required this.badgeLarge,
    required this.bannerTitle,
    required this.monoBody,
    required this.streakValue,
    required this.monoRank,
    required this.flowLead,
    required this.flowFact,
    required this.flowNote,
    required this.choiceBody,
    required this.hintLead,
    required this.segmentLarge,
    required this.themeTileName,
    required this.timeField,
    required this.timeColon,
    required this.leadInCount,
    required this.getReady,
    required this.leadInTarget,
    required this.stopwatchTime,
    required this.stopwatchHeld,
    required this.holdTitle,
    required this.holdOf,
    required this.holdOvertime,
    required this.holdNote,
    required this.stopButton,
    required this.holdResultLine,
    required this.holdDiscard,
  });

  factory AppText.from(AppTokens t) {
    // Every style pins its line height. Left unset, it would inherit
    // Material 3's default typography (1.43 for body text) through
    // DefaultTextStyle, and every line would be taller than drawn. The
    // values are each font's CSS `normal` (ascent + descent): Manrope
    // 1.366, JetBrains Mono 1.32. The markup's explicit line heights
    // (1.45, 1.5) override them.
    TextStyle ui(
      double size,
      FontWeight w,
      Color c, {
      double ls = 0,
      double height = _manropeNormal,
    }) => TextStyle(
      fontFamily: AppFonts.ui,
      fontSize: size,
      fontWeight: w,
      color: c,
      letterSpacing: ls * size,
      height: height,
    );
    TextStyle mono(double size, Color c) => TextStyle(
      fontFamily: AppFonts.mono,
      fontSize: size,
      fontWeight: FontWeight.w500,
      color: c,
      height: _monoNormal,
    );
    const regular = FontWeight.w400;
    const semi = FontWeight.w600;
    const bold = FontWeight.w700;
    return AppText(
      screenTitle: ui(24, bold, t.text, ls: -0.01),
      detailTitle: ui(22, bold, t.text, ls: -0.01),
      dialogTitle: ui(20, bold, t.text),
      display: ui(34, bold, t.text, ls: -0.02),
      sectionLabel: ui(12, bold, t.muted, ls: 0.08),
      tileTitle: ui(18, bold, t.text),
      rowTitle: ui(16, semi, t.text),
      body: ui(15, regular, t.text),
      bodyMuted: ui(15, regular, t.muted, height: 1.5),
      input: ui(16, regular, t.text),
      secondary: ui(13, regular, t.muted),
      fieldLabel: ui(12, semi, t.muted),
      hint: ui(12, regular, t.muted),
      caption: ui(11, regular, t.muted),
      tag: ui(11, semi, t.muted),
      roundTitle: ui(14, bold, t.text),
      chip: ui(14, FontWeight.w500, t.text),
      button: ui(16, bold, t.onPrimary),
      buttonSecondary: ui(16, semi, t.text),
      buttonCompact: ui(15, semi, t.text),
      buttonSmall: ui(14, semi, t.text),
      stepperValue: mono(44, t.text),
      statValue: mono(20, t.primaryText),
      timer: mono(30, t.text),
      mono: mono(14, t.text),
      drawerSection: ui(11, bold, t.muted, ls: 0.08),
      themeTag: ui(10, semi, t.muted, ls: 0.06),
      bodyStrong: ui(15, semi, t.text),
      paragraph: ui(14, regular, t.muted, height: 1.5),
      footnote: ui(13, regular, t.muted, height: 1.5),
      smallNote: ui(13, regular, t.muted, height: 1.45),
      fieldNote: ui(12, regular, t.muted, height: 1.45),
      badge: ui(12, bold, t.text),
      monoSet: mono(15, t.text),
      monoValue: mono(18, t.text),
      cardTitle: ui(16, bold, t.text),
      monoSmall: mono(13, t.muted),
      monoInput: mono(17, t.text),
      monoAxis: mono(11, t.muted),
      statLarge: mono(22, t.text),
      inlineMuted: ui(14, regular, t.muted),
      sheetTitleLarge: ui(24, bold, t.text),
      entryTitle: ui(17, bold, t.text),
      heroTitle: ui(30, bold, t.text, ls: -0.02, height: 1.15),
      flowTitle: ui(28, bold, t.text, ls: -0.02, height: 1.15),
      routineTitle: ui(30, bold, t.text, ls: -0.02),
      badgeLarge: ui(13, bold, t.text),
      bannerTitle: ui(14, bold, t.text),
      monoBody: mono(16, t.text),
      streakValue: mono(24, t.text),
      monoRank: mono(12, t.muted),
      flowLead: ui(16, regular, t.muted, height: 1.5),
      flowFact: ui(15, regular, t.text, height: 1.4),
      flowNote: ui(13, regular, t.muted, height: 1.4),
      choiceBody: ui(14, regular, t.muted, height: 1.45),
      hintLead: ui(14, regular, t.text, height: 1.5),
      segmentLarge: ui(15, semi, t.text),
      themeTileName: ui(12, FontWeight.w500, t.text),
      timeField: mono(28, t.text),
      timeColon: ui(28, bold, t.text),
      leadInCount: mono(120, t.text).copyWith(height: 1),
      getReady: ui(20, semi, t.muted),
      leadInTarget: ui(16, semi, t.muted),
      stopwatchTime: mono(84, t.text).copyWith(height: 1),
      stopwatchHeld: mono(72, t.text).copyWith(height: 1.1),
      holdTitle: ui(18, bold, t.text, height: 22 / 18),
      holdOf: ui(20, regular, t.muted),
      holdOvertime: ui(22, bold, t.mark),
      holdNote: ui(16, semi, t.muted),
      stopButton: ui(22, bold, t.onPrimary),
      holdResultLine: ui(15, regular, t.muted),
      holdDiscard: ui(15, bold, t.muted),
    );
  }

  /// Top-level app bar title (24/w700).
  final TextStyle screenTitle;

  /// Detail screen and sheet title (22/w700).
  final TextStyle detailTitle;

  /// Dialog title (20/w700).
  final TextStyle dialogTitle;

  /// Home day label (34/w700).
  final TextStyle display;

  /// Uppercase section label; callers upper-case the string.
  final TextStyle sectionLabel;

  /// Category tile and drawer header (18/w700).
  final TextStyle tileTitle;

  /// Card and row titles (16/w600).
  final TextStyle rowTitle;

  /// Body text (15).
  final TextStyle body;

  /// Muted paragraph (15, line-height 1.5): empty-state text.
  final TextStyle bodyMuted;

  /// Text field content (16).
  final TextStyle input;

  /// Meta lines (13, muted).
  final TextStyle secondary;

  /// Field labels (12/w600, muted).
  final TextStyle fieldLabel;

  /// Hints under fields (12, muted).
  final TextStyle hint;

  /// Small captions (11, muted): "top set", "Soon".
  final TextStyle caption;

  /// A small tag (11/600, muted): "Superset with Pull-Up" (SSET-8).
  final TextStyle tag;

  /// "Round 2" on the combined Log (14/700, SSET-4).
  final TextStyle roundTitle;

  /// Chip and segmented labels (14/w500; selected w700).
  final TextStyle chip;

  /// Primary button label (16/w700, onPrimary).
  final TextStyle button;

  /// Secondary button label (16/w600).
  final TextStyle buttonSecondary;

  /// Compact secondary button label (15/w600).
  final TextStyle buttonCompact;

  /// Small secondary button label (14/w600): "Use default rest time".
  final TextStyle buttonSmall;
  final TextStyle stepperValue;
  final TextStyle statValue;
  final TextStyle timer;

  /// Mono numbers (14): set text, top set, times.
  final TextStyle mono;

  /// Drawer group label (11/w700, 0.08em, muted): "LATER".
  final TextStyle drawerSection;

  /// The DEFAULT tag on a theme card (board 87, 10/w600, 0.06em).
  final TextStyle themeTag;

  /// Body emphasis (15/w600): "No sets yet", "New category".
  final TextStyle bodyStrong;

  /// Muted paragraph (14, line-height 1.5): dialog body, intros.
  final TextStyle paragraph;

  /// Muted footnote (13, line-height 1.5): Categories footnote.
  final TextStyle footnote;

  /// Muted note (13, line-height 1.45): "No sets yet" text.
  final TextStyle smallNote;

  /// Field note (12, line-height 1.45, muted): Hide category note.
  final TextStyle fieldNote;

  /// Set number badge (12/w700).
  final TextStyle badge;

  /// Mono set text (15): set rows, "3 days".
  final TextStyle monoSet;

  /// Mono value (18): Settings rest timer.
  final TextStyle monoValue;

  /// Card heading (16/w700): History card date.
  final TextStyle cardTitle;

  /// Small muted mono (13): History card time.
  final TextStyle monoSmall;

  /// Mono field text (17): Edit session reps and weight.
  final TextStyle monoInput;

  /// Chart axis labels (mono 11, muted).
  final TextStyle monoAxis;

  /// Stat tile value (mono 22): Graph Best / Sessions.
  final TextStyle statLarge;

  /// Inline muted text (14): the "to" between range chips.
  final TextStyle inlineMuted;

  /// Large sheet title (24/w700): the Unfinished sheet.
  final TextStyle sheetTitleLarge;

  /// Home detail card title (17/w700).
  final TextStyle entryTitle;

  /// The banner slot's separator label, SAMPLE AD (10/w600, 0.08em,
  /// muted; ADS-6).

  /// First-run headline (30/w700, line height 1.15).
  final TextStyle heroTitle;

  /// First-run step title (28/w700, line height 1.15): "Choose presets".
  final TextStyle flowTitle;

  /// A finished routine's name (30/w700): the rating page, board 170.
  final TextStyle routineTitle;

  /// Large step badge (13/w700): "How it works".
  final TextStyle badgeLarge;

  /// Draft banner title (14/w700).
  final TextStyle bannerTitle;

  /// Mono value (16): Weight history rows.
  final TextStyle monoBody;

  /// Current streak (mono 24): the streak sheet (wireframe 40).
  final TextStyle streakValue;

  /// Rank number (mono 12, muted): Statistics "Most trained" rows.
  final TextStyle monoRank;

  /// First run (59 to 61): Welcome's line (16, 1.5, muted), its facts (15,
  /// 1.4), the Units helpers (13, 1.4, muted), the Start cards' text (14,
  /// 1.45, muted) and the large segments' label (15/600).
  final TextStyle flowLead;
  final TextStyle flowFact;
  final TextStyle flowNote;
  final TextStyle choiceBody;
  final TextStyle segmentLarge;

  /// A theme tile's name in the compact picker (THEME-13, 12/500; the
  /// selected one is [badge], 12/700).
  final TextStyle themeTileName;

  /// The typed-time pop-up's min and sec fields (POP-1, board 137: mono
  /// 28) and the colon between them (28/700).
  final TextStyle timeField;
  final TextStyle timeColon;

  /// The first-set hint's text (H1, 14, line-height 1.5).
  final TextStyle hintLead;

  /// The lead-in's 3, 2, 1 (boards 181, 182: mono 120, line-height 1),
  /// "Get ready" under it (20 semibold) and "of 1:00" under the ring (16
  /// semibold).
  final TextStyle leadInCount;
  final TextStyle getReady;
  final TextStyle leadInTarget;

  /// The stopwatch's time (boards 139, 140: mono 84, line-height 1).
  final TextStyle stopwatchTime;

  /// The result view's time held (boards 141 to 143: mono 72, 1.1).
  final TextStyle stopwatchHeld;

  /// The stopwatch header's exercise (18 bold, line-height 22).
  final TextStyle holdTitle;

  /// "of 1:00" and "No target" under the stopwatch's time (20).
  final TextStyle holdOf;

  /// "+0:02" past the goal (board 140: 22 bold, the mark colour).
  final TextStyle holdOvertime;

  /// "Goal reached" under the ring (16 semibold).
  final TextStyle holdNote;

  /// The stopwatch's Stop (22 bold on the fill).
  final TextStyle stopButton;

  /// "Goal 1:00 · +0:02" in the result view (15).
  final TextStyle holdResultLine;

  /// The result view's Discard (15 bold).
  final TextStyle holdDiscard;

  @override
  AppText copyWith() => this;

  @override
  AppText lerp(AppText? other, double t) {
    if (other == null) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return AppText(
      screenTitle: l(screenTitle, other.screenTitle),
      detailTitle: l(detailTitle, other.detailTitle),
      dialogTitle: l(dialogTitle, other.dialogTitle),
      display: l(display, other.display),
      sectionLabel: l(sectionLabel, other.sectionLabel),
      tileTitle: l(tileTitle, other.tileTitle),
      rowTitle: l(rowTitle, other.rowTitle),
      body: l(body, other.body),
      bodyMuted: l(bodyMuted, other.bodyMuted),
      input: l(input, other.input),
      secondary: l(secondary, other.secondary),
      fieldLabel: l(fieldLabel, other.fieldLabel),
      hint: l(hint, other.hint),
      caption: l(caption, other.caption),
      tag: l(tag, other.tag),
      roundTitle: l(roundTitle, other.roundTitle),
      chip: l(chip, other.chip),
      button: l(button, other.button),
      buttonSecondary: l(buttonSecondary, other.buttonSecondary),
      buttonCompact: l(buttonCompact, other.buttonCompact),
      buttonSmall: l(buttonSmall, other.buttonSmall),
      stepperValue: l(stepperValue, other.stepperValue),
      statValue: l(statValue, other.statValue),
      timer: l(timer, other.timer),
      mono: l(mono, other.mono),
      drawerSection: l(drawerSection, other.drawerSection),
      themeTag: l(themeTag, other.themeTag),
      bodyStrong: l(bodyStrong, other.bodyStrong),
      paragraph: l(paragraph, other.paragraph),
      footnote: l(footnote, other.footnote),
      smallNote: l(smallNote, other.smallNote),
      fieldNote: l(fieldNote, other.fieldNote),
      badge: l(badge, other.badge),
      monoSet: l(monoSet, other.monoSet),
      monoValue: l(monoValue, other.monoValue),
      cardTitle: l(cardTitle, other.cardTitle),
      monoSmall: l(monoSmall, other.monoSmall),
      monoInput: l(monoInput, other.monoInput),
      monoAxis: l(monoAxis, other.monoAxis),
      statLarge: l(statLarge, other.statLarge),
      inlineMuted: l(inlineMuted, other.inlineMuted),
      sheetTitleLarge: l(sheetTitleLarge, other.sheetTitleLarge),
      entryTitle: l(entryTitle, other.entryTitle),
      heroTitle: l(heroTitle, other.heroTitle),
      flowTitle: l(flowTitle, other.flowTitle),
      routineTitle: l(routineTitle, other.routineTitle),
      badgeLarge: l(badgeLarge, other.badgeLarge),
      bannerTitle: l(bannerTitle, other.bannerTitle),
      monoBody: l(monoBody, other.monoBody),
      streakValue: l(streakValue, other.streakValue),
      monoRank: l(monoRank, other.monoRank),
      flowLead: l(flowLead, other.flowLead),
      flowFact: l(flowFact, other.flowFact),
      flowNote: l(flowNote, other.flowNote),
      choiceBody: l(choiceBody, other.choiceBody),
      hintLead: l(hintLead, other.hintLead),
      segmentLarge: l(segmentLarge, other.segmentLarge),
      themeTileName: l(themeTileName, other.themeTileName),
      timeField: l(timeField, other.timeField),
      timeColon: l(timeColon, other.timeColon),
      leadInCount: l(leadInCount, other.leadInCount),
      getReady: l(getReady, other.getReady),
      leadInTarget: l(leadInTarget, other.leadInTarget),
      stopwatchTime: l(stopwatchTime, other.stopwatchTime),
      stopwatchHeld: l(stopwatchHeld, other.stopwatchHeld),
      holdTitle: l(holdTitle, other.holdTitle),
      holdOf: l(holdOf, other.holdOf),
      holdOvertime: l(holdOvertime, other.holdOvertime),
      holdNote: l(holdNote, other.holdNote),
      stopButton: l(stopButton, other.stopButton),
      holdResultLine: l(holdResultLine, other.holdResultLine),
      holdDiscard: l(holdDiscard, other.holdDiscard),
    );
  }
}
