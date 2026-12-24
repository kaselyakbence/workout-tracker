import 'package:flutter/material.dart';

import '../../domain/settings/appearance.dart';
import '../../domain/settings/contrast.dart';

/// Colour tokens, one instance per palette (THEME-3, THEME-4).
///
/// The first twelve fields are the palette roles of DESIGN_TOKENS.md
/// (`docs/sprint7/palettes.json`, eight palettes): feature code reads them
/// through `context.tokens` and never hard-codes colours. `dangerText`,
/// `dangerLine` and `scrim` are the colours the palettes have no role for
/// (Q63): one value per mode, the same in every theme. (React analogy: a
/// typed theme object provided via context.)
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.bg,
    required this.surface,
    required this.border,
    required this.border2,
    required this.divider,
    required this.track,
    required this.text,
    required this.muted,
    required this.tint,
    required this.primary,
    required this.onPrimary,
    required this.primaryText,
    required this.dangerText,
    required this.dangerLine,
    required this.scrim,
    required this.warning,
    required this.warningTint,
  });

  /// Page background.
  final Color bg;

  /// Cards, sheets, the menu, raised bottom panels.
  final Color surface;

  /// Lines at three strengths: card outlines ([border]), stronger outlines,
  /// dashed "add" outlines and inactive marks ([border2]), and the divider
  /// between set rows ([divider]), softer than [border].
  final Color border;
  final Color border2;
  final Color divider;

  /// Inactive tracks and raised controls: segmented tracks, badges, set
  /// number discs, the round controls on a bottom panel.
  final Color track;
  final Color text;

  /// Secondary text, and disabled text and icons.
  final Color muted;

  /// Fill of the one-time hint cards and callouts (HINT-3).
  final Color tint;

  /// Fills, marks and lines in the theme colour: primary actions,
  /// selections, charts, outlines on a transparent background.
  final Color primary;

  /// Text and icons on a [primary] fill.
  final Color onPrimary;

  /// [primary] as small text or a link (stat values, highlighted numbers);
  /// a deeper shade where [primary] lacks 4.5:1 as text (THEME-12).
  final Color primaryText;

  /// The theme colour for marks, lines and outlines on [bg] or [surface]
  /// (the page bar, outline dots, rings, selected outlines, chart marks):
  /// [primary] where it has 3:1 on [bg], else [primaryText] (THEME-15;
  /// only Neon light, where lime is a fill only). Not a palette role:
  /// derived from two of them.
  Color get mark =>
      ContrastRules.markUsesPrimary(primary.toARGB32(), bg.toARGB32())
      ? primary
      : primaryText;

  /// The selected option's label on [track] (the Weight graph's ranges,
  /// board 190): [primaryText] where it can be read there, else [text] (the
  /// light palettes, 3.9 to 4.4:1). Derived, like [mark].
  Color get onTrack =>
      ContrastRules.ratio(primaryText.toARGB32(), track.toARGB32()) >=
          ContrastRules.textTarget
      ? primaryText
      : text;
  final Color dangerText;
  final Color dangerLine;
  final Color scrim;

  /// The unusual-value coral (WARN-3): the warned field's outline and value,
  /// the warning line and the outlined button's border and label. One
  /// value per mode, the same in every theme, separate from [primary].
  final Color warning;

  /// The fill of the warning button: [bg] mixed 12% with [warning] in dark
  /// mode, [surface] mixed 10% with it in light mode (WARN-3, boards 120
  /// to 127).
  final Color warningTint;

  /// The twelve palette roles by their DESIGN_TOKENS names, in that order.
  Map<String, Color> get roles => {
    'bg': bg,
    'surface': surface,
    'border': border,
    'border2': border2,
    'divider': divider,
    'track': track,
    'text': text,
    'muted': muted,
    'tint': tint,
    'primary': primary,
    'onPrimary': onPrimary,
    'primaryText': primaryText,
  };

  bool get isDark => bg.computeLuminance() < 0.5;

  /// Scrim with the wireframe's dark opacity for this overlay kind
  /// ([AppScrim]); light mode always uses the lighter [scrim].
  Color scrimAt(double darkOpacity) =>
      isDark ? Color.fromRGBO(0, 0, 0, darkOpacity) : scrim;

  /// The palette of [theme] in dark or light mode (THEME-1, THEME-6).
  static AppTokens of(ThemeId theme, {required bool dark}) => switch (theme) {
    ThemeId.cobalt => dark ? cobaltDark : cobaltLight,
    ThemeId.blush => dark ? blushDark : blushLight,
    ThemeId.forest => dark ? forestDark : forestLight,
    ThemeId.neon => dark ? neonDark : neonLight,
  };

  /// The default theme's palettes (Cobalt, THEME-1): the error screen, the
  /// debug launcher and tests that need one fixed palette.
  static const dark = cobaltDark;
  static const light = cobaltLight;

  // Per mode, outside the palettes (Q63).
  static const _darkDangerText = Color(0xFFFF9A8F);
  static const _darkDangerLine = Color(0xFF5A3B3B);
  static const _darkScrim = Color(0xA8000000); // ~0.66
  static const _lightDangerText = Color(0xFFB3261E);
  static const _lightDangerLine = Color(0xFFE2B5B0);
  static const _lightScrim = Color(0x66000000); // 0.40
  static const _darkWarning = Color(0xFFD9847C);
  static const _lightWarning = Color(0xFFB03A32);

  static const cobaltLight = AppTokens(
    bg: Color(0xFFE9EDF2),
    surface: Color(0xFFF7F9FB),
    border: Color(0xFFCFD6DF),
    border2: Color(0xFFB9C2CE),
    divider: Color(0xFFDAE0E8),
    track: Color(0xFFD3DAE3),
    text: Color(0xFF12161C),
    muted: Color(0xFF5C6676),
    tint: Color(0xFFDCE6FA),
    primary: Color(0xFF2457E6),
    onPrimary: Color(0xFFFFFFFF),
    primaryText: Color(0xFF2457E6),
    dangerText: _lightDangerText,
    dangerLine: _lightDangerLine,
    scrim: _lightScrim,
    warning: _lightWarning,
    warningTint: Color(0xFFF0E6E7),
  );

  static const cobaltDark = AppTokens(
    bg: Color(0xFF0F1319),
    surface: Color(0xFF171C25),
    border: Color(0xFF263040),
    border2: Color(0xFF36435A),
    divider: Color(0xFF1D2530),
    track: Color(0xFF222B38),
    text: Color(0xFFE8EDF5),
    muted: Color(0xFF8F9BB0),
    tint: Color(0xFF121D3A),
    primary: Color(0xFF6C8CFF),
    onPrimary: Color(0xFF0F1319),
    primaryText: Color(0xFF6C8CFF),
    dangerText: _darkDangerText,
    dangerLine: _darkDangerLine,
    scrim: _darkScrim,
    warning: _darkWarning,
    warningTint: Color(0xFF272125),
  );

  static const blushLight = AppTokens(
    bg: Color(0xFFF3EBDD),
    surface: Color(0xFFFBF7EE),
    border: Color(0xFFDDCFB6),
    border2: Color(0xFFCDBDA1),
    divider: Color(0xFFE6DAC5),
    track: Color(0xFFE4D7BF),
    text: Color(0xFF2A2320),
    muted: Color(0xFF74695E),
    tint: Color(0xFFF9E2EA),
    primary: Color(0xFFD6336C),
    onPrimary: Color(0xFFFFFFFF),
    primaryText: Color(0xFFC3275E),
    dangerText: _lightDangerText,
    dangerLine: _lightDangerLine,
    scrim: _lightScrim,
    warning: _lightWarning,
    warningTint: Color(0xFFF4E4DB),
  );

  static const blushDark = AppTokens(
    bg: Color(0xFF201E1F),
    surface: Color(0xFF2A2728),
    border: Color(0xFF403C3D),
    border2: Color(0xFF514C4E),
    divider: Color(0xFF332F30),
    track: Color(0xFF383435),
    text: Color(0xFFF3EEEA),
    muted: Color(0xFFAEA6A4),
    tint: Color(0xFF2E2127),
    primary: Color(0xFFE87FA5),
    onPrimary: Color(0xFF201E1F),
    primaryText: Color(0xFFE87FA5),
    dangerText: _darkDangerText,
    dangerLine: _darkDangerLine,
    scrim: _darkScrim,
    warning: _darkWarning,
    warningTint: Color(0xFF362A2A),
  );

  static const forestLight = AppTokens(
    bg: Color(0xFFE7EAE6),
    surface: Color(0xFFF5F7F4),
    border: Color(0xFFCBD1C9),
    border2: Color(0xFFB6BDB3),
    divider: Color(0xFFD8DDD5),
    track: Color(0xFFD1D7CE),
    text: Color(0xFF141914),
    muted: Color(0xFF5F6A5E),
    tint: Color(0xFFD8EBDF),
    primary: Color(0xFF1B6B47),
    onPrimary: Color(0xFFFFFFFF),
    primaryText: Color(0xFF1B6B47),
    dangerText: _lightDangerText,
    dangerLine: _lightDangerLine,
    scrim: _lightScrim,
    warning: _lightWarning,
    warningTint: Color(0xFFEEE4E1),
  );

  static const forestDark = AppTokens(
    bg: Color(0xFF121512),
    surface: Color(0xFF1B1F1B),
    border: Color(0xFF2D342D),
    border2: Color(0xFF3D463D),
    divider: Color(0xFF222822),
    track: Color(0xFF272E27),
    text: Color(0xFFE9EDE7),
    muted: Color(0xFF98A397),
    tint: Color(0xFF19261F),
    primary: Color(0xFF6CAC8C),
    onPrimary: Color(0xFF0F1511),
    primaryText: Color(0xFF6CAC8C),
    dangerText: _darkDangerText,
    dangerLine: _darkDangerLine,
    scrim: _darkScrim,
    warning: _darkWarning,
    warningTint: Color(0xFF2A221F),
  );

  static const neonLight = AppTokens(
    bg: Color(0xFFF4F5F2),
    surface: Color(0xFFFFFFFF),
    border: Color(0xFFD9DCD6),
    border2: Color(0xFFC3C8C0),
    divider: Color(0xFFE5E8E2),
    track: Color(0xFFE3E6DF),
    text: Color(0xFF16181A),
    muted: Color(0xFF5C636B),
    tint: Color(0xFFEEF7D2),
    primary: Color(0xFFC8F25C),
    onPrimary: Color(0xFF0E0F11),
    primaryText: Color(0xFF59780A),
    dangerText: _lightDangerText,
    dangerLine: _lightDangerLine,
    scrim: _lightScrim,
    warning: _lightWarning,
    warningTint: Color(0xFFF7EBEA),
  );

  /// The original look (THEME-14): lime on near-black.
  static const neonDark = AppTokens(
    bg: Color(0xFF0E0F11),
    surface: Color(0xFF17191C),
    border: Color(0xFF2A2F36),
    border2: Color(0xFF3A4048),
    divider: Color(0xFF1F2328),
    track: Color(0xFF222629),
    text: Color(0xFFECEDEF),
    muted: Color(0xFF9BA1AA),
    tint: Color(0xFF14180B),
    primary: Color(0xFFC8F25C),
    onPrimary: Color(0xFF0E0F11),
    primaryText: Color(0xFFC8F25C),
    dangerText: _darkDangerText,
    dangerLine: _darkDangerLine,
    scrim: _darkScrim,
    warning: _darkWarning,
    warningTint: Color(0xFF261D1E),
  );

  @override
  AppTokens copyWith({
    Color? bg,
    Color? surface,
    Color? border,
    Color? border2,
    Color? divider,
    Color? track,
    Color? text,
    Color? muted,
    Color? tint,
    Color? primary,
    Color? onPrimary,
    Color? primaryText,
    Color? dangerText,
    Color? dangerLine,
    Color? scrim,
    Color? warning,
    Color? warningTint,
  }) {
    return AppTokens(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      border: border ?? this.border,
      border2: border2 ?? this.border2,
      divider: divider ?? this.divider,
      track: track ?? this.track,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      tint: tint ?? this.tint,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryText: primaryText ?? this.primaryText,
      dangerText: dangerText ?? this.dangerText,
      dangerLine: dangerLine ?? this.dangerLine,
      scrim: scrim ?? this.scrim,
      warning: warning ?? this.warning,
      warningTint: warningTint ?? this.warningTint,
    );
  }

  @override
  AppTokens lerp(AppTokens? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppTokens(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      border: l(border, other.border),
      border2: l(border2, other.border2),
      divider: l(divider, other.divider),
      track: l(track, other.track),
      text: l(text, other.text),
      muted: l(muted, other.muted),
      tint: l(tint, other.tint),
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      primaryText: l(primaryText, other.primaryText),
      dangerText: l(dangerText, other.dangerText),
      dangerLine: l(dangerLine, other.dangerLine),
      scrim: l(scrim, other.scrim),
      warning: l(warning, other.warning),
      warningTint: l(warningTint, other.warningTint),
    );
  }
}

/// Spacing scale (DESIGN_TOKENS "Shape, spacing, size"). Theme-independent.
abstract final class AppSpace {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 10;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;

  /// Horizontal screen padding.
  static const double screen = 20;
}

/// Corner radii from the wireframe markup. Theme-independent.
abstract final class AppRadius {
  /// The stopwatch (boards 139 to 144, sprint 8): Stop and the result
  /// view's Add buttons.
  static const double stopButton = 22;
  static const double holdChoice = 20;

  static const double handle = 2;

  /// A page bar segment (NAV-23).
  static const double pageBarSegment = 2;
  static const double soonTag = 8;

  /// The "Needed by Routines" tag (62, 63).
  static const double presetTag = 10;

  /// First run: Welcome's logo square (59), a Start card and its icon
  /// square (61).
  static const double welcomeLogo = 30;
  static const double choiceCard = 20;
  static const double choiceIcon = 16;
  static const double segment = 10;

  /// The label of a tapped point on the Weight graph (board 190).
  static const double chartMarkLabel = 9;
  static const double iconButton = 12;
  static const double input = 14;
  static const double segmentTrack = 14;
  static const double drawerItem = 14;
  static const double logo = 14;
  static const double button = 16;
  static const double card = 16;
  static const double statTile = 16;
  static const double settingsCard = 18;

  /// The Reminders card's "notifications are off" notice and the
  /// permission question's Continue (boards 111, 112).
  static const double reminderNotice = 14;
  static const double tile = 18;

  /// Hint cards (H1, H4, H6) and callouts with an arrow (H2, H3, H5),
  /// HINT-3.
  static const double hintCard = 18;
  static const double hintCallout = 16;
  static const double fab = 20;
  static const double toolTile = 20;
  static const double chip = 22;
  static const double bottomBar = 22;
  static const double sheet = 24;
  static const double dialog = 24;
  static const double emptyIcon = 30;

  /// The picker's square checkbox (wireframes 55, 56).
  static const double checkbox = 7;

  /// A theme card's swatch and its bars (board 87, four cards).
  static const double themeSwatch = 12;
  static const double themeSwatchBar = 3;
  static const double themeSwatchBarThin = 2;

  /// The compact picker's tile, its swatch and bars (THEME-13, board 100).
  static const double themeTile = 14;
  static const double themeTileSwatch = 9;
  static const double themeTileBar = 3;
  static const double themeTileBarThin = 2;
  static const double switchTrack = 15;
  static const double menuSwitch = 13;

  /// The run screen's progress segments (wireframe 34) and the Statistics
  /// ranking bars (wireframe 39).
  static const double progressBar = 3;

  /// The Statistics "Exercises | Categories" options (wireframe 39).
  static const double rankOption = 9;

  /// The flame square of the streak sheet (wireframes 40, 83, FIX-38a).
  static const double flame = 16;

  /// The header's streak pill (wireframe 1, STREAK-10).
  static const double streakPill = 18;

  /// The set being edited on Log (wireframe 57, FIX-33b).
  static const double editingSet = 12;
}

/// Fixed sizes from the wireframe markup. Theme-independent.
abstract final class AppSize {
  /// The Time card's line under the value ("No target", boards 133, 136).
  static const double stepperSubline = 16;

  /// The Use weight field (boards 145 to 150): at least 56 high.
  static const double useWeightRow = 56;

  /// Card, chip and field outlines. In the wireframes (CSS border-box) the
  /// border takes layout space, so widgets whose outline is painted over
  /// their padding (Material shapes, input borders) add it to the padding.
  static const double border = 1;

  /// The unusual-value outlines (WARN-2): the warned field card's (its
  /// padding drops by 1 to keep the size) and the warning button's.
  static const double warnedField = 2;
  static const double warningOutline = 1.5;

  /// The stopwatch (boards 139 to 144, sprint 8): the ring while it runs
  /// and in the result view, its stroke, Stop, the Add buttons and their
  /// outline, and the Time card's 34 dp play/stop disc (133, 135).
  static const double holdRing = 320;
  static const double holdResultRing = 280;
  static const double holdRingStroke = 16;
  static const double stopButton = 76;
  static const double holdChoice = 68;
  static const double holdChoiceOutline = 1.5;
  static const double holdDisc = 34;
  static const double holdDiscOutline = 1.5;

  /// The warning line's alert icon (boards 114 to 119).
  static const double warningIcon = 20;

  static const double minTouch = 44;

  /// The Weight graph (board 190): a range option as drawn (its target is
  /// 44) and the label of a tapped point.
  static const double trendRange = 34;
  static const double chartMarkLabel = 28;

  /// The arrow of a hint callout: a 12 dp square turned 45° (HINT-3).
  static const double hintArrow = 12;
  static const double appBarHeight = 64;

  /// The main pages' page bar (NAV-23): its row and each segment.
  static const double pageBarHeight = 10;
  static const double pageBarSegment = 4;
  static const double iconButton = 44;
  static const double icon = 22;
  static const double iconSmall = 18;
  static const double primaryButtonHeight = 54;

  /// The Streak saver row of the REMINDERS card (boards 110 to 112).
  static const double reminderRow = 76;

  /// Cancel beside "Save set N" while a set is edited (wireframe 57).
  static const double cancelEditWidth = 104;
  static const double compactButtonHeight = 52;
  static const double emptyButtonHeight = 56;

  /// First run: Welcome's logo square, its icon and fact dots (59), the
  /// Units segments (60) and a Start card's icon square (61).
  static const double welcomeLogo = 96;
  static const double welcomeLogoIcon = 52;
  static const double welcomeDot = 10;
  static const double flowSegment = 48;
  static const double choiceIcon = 52;
  static const double inputHeight = 52;
  static const double searchHeight = 48;
  static const double rowMinHeight = 72;
  static const double tileHeight = 112;
  static const double drawerWidth = 304;
  static const double fab = 60;

  /// The switch (wireframe 13): touch target, track and thumb.
  static const double switchTargetWidth = 56;
  static const double switchTrackWidth = 52;
  static const double switchTrackHeight = 30;
  static const double switchTrackPadding = 3;
  static const double switchThumb = 22;

  /// The menu's smaller switch (RM-1, board 85): 44 x 26, a 20 dp knob
  /// inset 3, no border.
  static const double menuSwitchWidth = 44;
  static const double menuSwitchHeight = 26;
  static const double menuSwitchKnob = 20;
  static const double menuSwitchInset = 3;
  static const double removeAdsRow = 60;
  static const double chipHeight = 44;

  /// An icon inside a chip (the picker's Cardio chip, wireframes 55, 56).
  static const double chipIcon = 16;
  static const double emptyIcon = 96;

  /// Accent outlines: draft banner, active routine, NEXT UP, Home's
  /// routine card (wireframes 1, 31, 34, 36).
  static const double accentOutline = 1.5;

  /// The square icon box of the Home banner cards (wireframes 1, 36).
  static const double iconBox = 36;

  /// The header's streak pill inside its 44 dp target, and the sheet's
  /// week dots and flame block (wireframes 1, 40, STREAK-10 to STREAK-12).
  static const double streakPillHeight = 36;
  static const double streakDot = 22;
  static const double streakDotRing = 2;
  static const double flameBlock = 52;

  /// The centred flame in the sheet's block: the wireframe's 38 dp svg
  /// shows a 20 unit viewBox, so the 24 box is 38 × 24 / 20, and the flame
  /// is about 29.5 dp tall (FIX-38a).
  static const double flameGlyph = 45.6;

  /// The perfect streak's double ring around the flame block (wireframe
  /// 83, FIX-39b): a gap in the sheet colour, then the accent ring.
  static const double perfectRingGap = 4;
  static const double perfectRing = 2;

  /// The star before the perfect counter "12 of 12" (wireframe 83).
  static const double perfectStar = 13;

  /// Routines (sprint 2, wireframes 31 to 38).
  static const double playButton = 52;
  static const double routineRowMinHeight = 68;
  static const double editRowMinHeight = 64;

  /// Supersets (sprint 8, boards 164 to 169): the gap that holds the
  /// quiet link (28 dp disc, 14 dp glyph), the filled link on a group's
  /// divider (36 dp with a 3 dp ring, 16 dp glyph), and the History tag.
  static const double linkGap = 30;
  static const double linkQuiet = 28;
  static const double linkQuietGlyph = 14;
  static const double linkFilled = 36;
  static const double linkFilledGlyph = 16;
  static const double linkRing = 3;
  static const double supersetTag = 22;
  static const double supersetSetRow = 52;
  static const double statusDot = 28;
  static const double progressBarHeight = 6;
  static const double pickerSheetHeight = 700;

  /// The routine editor's multi-select picker (wireframes 55, 56): a taller
  /// sheet with square checkboxes.
  static const double pickerMultiSheetHeight = 740;
  static const double checkbox = 24;
  static const double checkboxTick = 14;

  /// The theme cards (board 87): the swatch, its two bars and the radio.
  static const double themeSwatchWidth = 68;
  static const double themeSwatchHeight = 50;
  static const double themeSwatchBar = 6;
  static const double themeSwatchBarThin = 4;
  static const double themeRadio = 24;

  /// The compact picker (THEME-13, board 100): the swatch, its bars, the
  /// selected tile's ring and its check badge.
  static const double themeTileSwatchHeight = 44;
  static const double themeTileBar = 6;
  static const double themeTileBarThin = 4;
  static const double themeTileRing = 2;
  static const double themeTileBadge = 18;
  static const double themeTileTick = 11;

  /// Records (PR-5, PR-6, boards 104, 105, 107): the new-record sheet's
  /// trophy disc and glyph (its ring is [perfectRingGap] + [perfectRing]),
  /// a record row, and the RECORD mark's trophy.
  static const double recordDisc = 68;
  static const double recordGlyph = 32;

  /// The Records screen's card disc (board 106) and the details sheet's
  /// (board 109), in `tint`.
  static const double recordCardDisc = 36;
  static const double recordDetailsDisc = 44;

  /// A Records card's minimum height (board 106).
  static const double recordCard = 74;

  /// The Records screen's chips: 36 dp drawn inside a 44 dp target.
  static const double recordChip = 36;
  static const double recordRow = 64;
  static const double recordMarkIcon = 14;
}

/// Scrim opacities from the wireframes (DESIGN_TOKENS: 0.62..0.70 dark).
abstract final class AppScrim {
  static const double drawer = 0.62;
  static const double sheet = 0.66;
  static const double dialog = 0.70;

  /// Light mode uses one lighter scrim (DESIGN_TOKENS, derived).
  static const double light = 0.40;
}

/// The frame of a theme card's swatch (board 87): a neutral grey that reads
/// on every palette, since the swatch shows a light and a dark half.
abstract final class ThemeSwatchColors {
  static const Color outline = Color(0x59808080); // rgba(128,128,128,0.35)
}

/// The sample ad's placeholder creative (ADS-4, boards 75, 76, 85). It
/// stands for a third party's ad, so it keeps these colours in both themes.
abstract final class AdColors {
  static const Color background = Color(0xFFE9EBEE);
  static const Color block = Color(0xFFB9BEC6);
  static const Color bar = Color(0xFF8E949D);
  static const Color button = Color(0xFF3D4450);
  static const Color badge = Color(0xFF5F6670);
  static const Color onDark = Color(0xFFFFFFFF);
}
