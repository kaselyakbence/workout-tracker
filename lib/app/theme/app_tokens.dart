import 'package:flutter/material.dart';

/// Colour tokens, one instance per palette (THEME-3).
///
/// The first twelve fields are the palette roles of DESIGN_TOKENS.md
/// (`docs/sprint6/PALETTES.md`): feature code reads them through
/// `context.tokens` and never hard-codes colours. The rest are colours the
/// palettes have no role for (Q63): `dangerText`, `dangerLine` and `scrim`
/// stay per mode; `surfaceDeep`, `barControl`, `lineDashed` and `mutedDim`
/// keep today's values until W3 maps them to `surface`, `border2` and
/// `muted`. (React analogy: a typed theme object provided via context.)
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
    required this.surfaceDeep,
    required this.barControl,
    required this.lineDashed,
    required this.mutedDim,
    required this.dangerText,
    required this.dangerLine,
    required this.scrim,
  });

  /// Page background.
  final Color bg;

  /// Cards, sheets, the menu.
  final Color surface;

  /// Lines at three strengths: card outlines ([border]), stronger outlines
  /// and inactive marks ([border2]), and the divider between set rows
  /// ([divider]), softer than [border].
  final Color border;
  final Color border2;
  final Color divider;

  /// Inactive tracks and raised controls: segmented tracks, badges, set
  /// number discs.
  final Color track;
  final Color text;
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

  /// A step below [surface] (raised bottom panels, Q63).
  final Color surfaceDeep;

  /// Fill of round controls on `surfaceDeep` bars (timer play button).
  /// Dark: [track] as drawn. Light: [track] equals `surfaceDeep`, so it
  /// uses `surface` to stay visible (derived).
  final Color barControl;
  final Color lineDashed;
  final Color mutedDim;
  final Color dangerText;
  final Color dangerLine;
  final Color scrim;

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

  /// The pre-sprint 6 look (the lime set), mapped to the roles. W3 replaces
  /// it with the six palettes.
  static const dark = AppTokens(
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
    surfaceDeep: Color(0xFF14161A),
    barControl: Color(0xFF222629),
    lineDashed: Color(0xFF5A626C),
    mutedDim: Color(0xFF7B828C),
    dangerText: Color(0xFFFF9A8F),
    dangerLine: Color(0xFF5A3B3B),
    scrim: Color(0xA8000000), // ~0.66
  );

  static const light = AppTokens(
    bg: Color(0xFFF4F5F2),
    surface: Color(0xFFFFFFFF),
    border: Color(0xFFD9DCD6),
    border2: Color(0xFFC4C8C1),
    divider: Color(0xFFE4E6E1),
    track: Color(0xFFECEEE9),
    text: Color(0xFF16181A),
    muted: Color(0xFF5C636B),
    tint: Color(0xFFF1F6E2),
    primary: Color(0xFFC8F25C),
    onPrimary: Color(0xFF0E0F11),
    primaryText: Color(0xFF4D6B00),
    surfaceDeep: Color(0xFFECEEE9),
    barControl: Color(0xFFFFFFFF),
    lineDashed: Color(0xFF9AA09A),
    mutedDim: Color(0xFF7A8089),
    dangerText: Color(0xFFB3261E),
    dangerLine: Color(0xFFE2B5B0),
    scrim: Color(0x66000000), // 0.40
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
    Color? surfaceDeep,
    Color? barControl,
    Color? lineDashed,
    Color? mutedDim,
    Color? dangerText,
    Color? dangerLine,
    Color? scrim,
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
      surfaceDeep: surfaceDeep ?? this.surfaceDeep,
      barControl: barControl ?? this.barControl,
      lineDashed: lineDashed ?? this.lineDashed,
      mutedDim: mutedDim ?? this.mutedDim,
      dangerText: dangerText ?? this.dangerText,
      dangerLine: dangerLine ?? this.dangerLine,
      scrim: scrim ?? this.scrim,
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
      surfaceDeep: l(surfaceDeep, other.surfaceDeep),
      barControl: l(barControl, other.barControl),
      lineDashed: l(lineDashed, other.lineDashed),
      mutedDim: l(mutedDim, other.mutedDim),
      dangerText: l(dangerText, other.dangerText),
      dangerLine: l(dangerLine, other.dangerLine),
      scrim: l(scrim, other.scrim),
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
  static const double iconButton = 12;
  static const double input = 14;
  static const double segmentTrack = 14;
  static const double drawerItem = 14;
  static const double logo = 14;
  static const double button = 16;
  static const double card = 16;
  static const double statTile = 16;
  static const double settingsCard = 18;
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
  /// Card, chip and field outlines. In the wireframes (CSS border-box) the
  /// border takes layout space, so widgets whose outline is painted over
  /// their padding (Material shapes, input borders) add it to the padding.
  static const double border = 1;

  static const double minTouch = 44;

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
  static const double statusDot = 28;
  static const double progressBarHeight = 6;
  static const double pickerSheetHeight = 700;

  /// The routine editor's multi-select picker (wireframes 55, 56): a taller
  /// sheet with square checkboxes.
  static const double pickerMultiSheetHeight = 740;
  static const double checkbox = 24;
  static const double checkboxTick = 14;
}

/// Scrim opacities from the wireframes (DESIGN_TOKENS: 0.62..0.70 dark).
abstract final class AppScrim {
  static const double drawer = 0.62;
  static const double sheet = 0.66;
  static const double dialog = 0.70;

  /// Light mode uses one lighter scrim (DESIGN_TOKENS, derived).
  static const double light = 0.40;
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
