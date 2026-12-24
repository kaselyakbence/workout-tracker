import 'package:flutter/material.dart';
import 'package:path_parsing/path_parsing.dart';

import '../../app/theme/app_theme.dart';

/// One vector icon from the wireframes, as SVG primitives on a square grid
/// (usually 24). Drawn by [AppIcon]; no SVG library is needed.
@immutable
class AppIconData {
  const AppIconData(
    this.paths, {
    this.rects = const [],
    this.circles = const [],
    this.grid = 24,
    this.filled = false,
    this.strokeWidth = 2,
  });

  /// SVG path `d` strings.
  final List<String> paths;

  /// `(x, y, w, h, rx)` rounded rectangles.
  final List<(double, double, double, double, double)> rects;

  /// `(cx, cy, r)` circles.
  final List<(double, double, double)> circles;
  final double grid;

  /// Filled shapes (dots, play) instead of round-capped strokes.
  final bool filled;

  /// Default stroke width in grid units; [AppIcon] can override it.
  final double strokeWidth;
}

/// Every icon used in the wireframes, with the exact path data
/// (docs/wireframes/*.dc.html). Stroke widths vary per use, so callers pass
/// the wireframe's value where it differs from the default.
abstract final class AppIcons {
  static const menu = AppIconData(['M4 7h16M4 12h16M4 17h10']);
  static const back = AppIconData(['M15 5l-7 7 7 7']);
  static const close = AppIconData(['M6 6l12 12M18 6L6 18'], strokeWidth: 2.2);
  static const chevronRight = AppIconData(
    ['M7 4l6 6-6 6'],
    grid: 20,
    strokeWidth: 1.8,
  );

  /// The category filter pill's chevron (wireframe 3, sprint 3).
  static const chevronDown = AppIconData(['M6 9l6 6 6-6'], strokeWidth: 2.2);

  /// The open Intervals row's chevron (board 161, INT-7).
  static const chevronUp = AppIconData(['M6 15l6-6 6 6']);

  /// The Log's note button (wireframe 7, LOG-1 (sprint 5)).
  static const note = AppIconData(['M5 4h14v12H9l-4 4V4z']);
  static const plus = AppIconData(['M12 5v14M5 12h14'], strokeWidth: 2.2);
  static const minus = AppIconData(['M5 12h14'], strokeWidth: 2.2);

  /// The unusual-value warning line (boards 114 to 119).
  static const alert = AppIconData(['M12 4l9 16H3z M12 10v4 M12 17h.01']);
  static const barbell = AppIconData(['M3 9v6M7 6v12M17 6v12M21 9v6M7 12h10']);
  static const home = AppIconData(['M4 11l8-7 8 7M6 10v10h12V10']);
  static const tools = AppIconData([
    'M14.5 6.5a4 4 0 0 0 4.8 4.8L20 12l-8 8a2.1 2.1 0 0 1-3-3l8-8z',
    'M5 5l3 3',
  ]);
  static const routines = AppIconData(['M5 5h14v14H5zM9 9h6M9 13h6']);

  /// The Cardio drawer item and empty state (wireframes 2, 46).
  static const cardio = AppIconData(['M3 12h4l2.5-6 4 12 2.5-6H21']);

  /// The routine picker's built-in Cardio chip (wireframes 55, 56).
  static const pulse = AppIconData([
    'M3 12h4l2-5 4 10 2-5h6',
  ], strokeWidth: 2.2);
  static const settings = AppIconData(
    [
      'M12 3v3M12 18v3M3 12h3M18 12h3M5.6 5.6l2.1 2.1M16.3 16.3l2.1 2.1'
          'M18.4 5.6l-2.1 2.1M7.7 16.3l-2.1 2.1',
    ],
    circles: [(12, 12, 3)],
  );
  static const dotsHorizontal = AppIconData(
    [],
    circles: [(5, 12, 1.8), (12, 12, 1.8), (19, 12, 1.8)],
    filled: true,
  );
  static const dotsVertical = AppIconData(
    [],
    circles: [(12, 5, 1.8), (12, 12, 1.8), (12, 19, 1.8)],
    filled: true,
  );
  static const lock = AppIconData(
    ['M8 11V8a4 4 0 0 1 8 0v3'],
    rects: [(5, 11, 14, 9, 2)],
  );

  /// The locked Count field's lock (boards 147 to 150): square corners.
  static const lockSquare = AppIconData([
    'M5 11h14v9H5z M8 11V8a4 4 0 0 1 8 0v3',
  ]);

  /// The menu's Remove ads row (RM-1, board 85): an "Ad" block, struck.
  static const noAds = AppIconData(
    ['M8 14l1.6-4 1.6 4M8.6 12.8h2M15 10v4', 'M4 20L20 4'],
    rects: [(3, 6, 18, 12, 3)],
  );
  static const pencil = AppIconData(['M4 20h4L19 9l-4-4L4 16v4z']);
  static const history = AppIconData([
    'M4 12a8 8 0 1 0 3-6.2M4 4v4h4M12 8v4l3 2',
  ]);
  static const reset = AppIconData(['M4 12a8 8 0 1 0 3-6.2M4 4v4h4']);
  static const play = AppIconData(['M8 5l11 7-11 7z'], filled: true);

  /// Not drawn in the wireframes: two filled bars sized to match [play].
  static const pause = AppIconData(
    [],
    rects: [(6.5, 5, 4, 14, 1.2), (13.5, 5, 4, 14, 1.2)],
    filled: true,
  );
  static const search = AppIconData(['M16 16l4 4'], circles: [(11, 11, 6.5)]);

  /// The Exercises category pill's filter mark (wireframe 3, sprint 5).
  static const filter = AppIconData(['M4 7h16M7 12h10M10 17h4']);
  static const calendar = AppIconData(
    ['M4 10h16M9 3v4M15 3v4'],
    rects: [(4, 5, 16, 15, 3)],
  );
  static const scale = AppIconData(
    ['M8.5 9.5a4.5 4.5 0 0 1 7 0M12 9.5l1.6-2'],
    rects: [(4, 4, 16, 16, 4)],
  );
  // Routines (sprint 2, wireframes 33 to 38).
  static const check = AppIconData(['M5 12.5l4.5 4.5L19 7.5'], strokeWidth: 3);

  /// The routine picker's checkbox tick (wireframes 55, 56).
  static const tick = AppIconData(['M5 12.5l4.5 4.5L19 7'], strokeWidth: 3.2);
  static const swap = AppIconData([
    'M7 4l-3 3 3 3M4 7h13M17 14l3 3-3 3M20 17H7',
  ]);
  static const skip = AppIconData(['M5 5l9 7-9 7zM19 5v14']);

  /// The superset link (sprint 8, boards 164 to 169).
  static const link = AppIconData([
    'M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71',
    'M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71',
  ]);
  static const forward = AppIconData(['M9 5l7 7-7 7'], strokeWidth: 2.2);
  static const grip = AppIconData(
    [],
    circles: [
      (9, 6, 1.6),
      (15, 6, 1.6),
      (9, 12, 1.6),
      (15, 12, 1.6),
      (9, 18, 1.6),
      (15, 18, 1.6),
    ],
    filled: true,
  );
  static const importExport = AppIconData([
    'M8 4v14M4 14l4 4 4-4M16 20V6M12 10l4-4 4 4',
  ]);
  // Log screen date/time (sprint 3, wireframes 7 and 41).
  /// The Statistics tool tile (wireframe 6, sprint 3).
  static const statistics = AppIconData([
    'M5 20v-8M12 20V5M19 20v-11',
  ], strokeWidth: 2.4);

  /// The streak glyph (wireframes 39 and 40, sprint 3), filled.
  static const flame = AppIconData([
    'M12 2c1 3.5-3.5 5.5-3.5 10a5.5 5.5 0 0 0 11 0c0-2.2-1-3.7-2.2-4.8'
        '-.1 2-1 3.2-2.3 3.5.4-3.3-.5-6.5-3-8.7z',
  ], filled: true);

  /// [flame] moved by (-2, +2.25) so its bounds (11 × 15.5) are centred in
  /// the 24 box (FIX-38b): the streak sheet and pill draw this one.
  static const flameCentred = AppIconData([
    'M10 4.25c1 3.5-3.5 5.5-3.5 10a5.5 5.5 0 0 0 11 0c0-2.2-1-3.7-2.2-4.8'
        '-.1 2-1 3.2-2.3 3.5.4-3.3-.5-6.5-3-8.7z',
  ], filled: true);

  /// The reminders bell (board 111, the permission question).
  static const bell = AppIconData([
    'M6 17h12l-1.5-2V11a4.5 4.5 0 0 0-9 0v4L6 17zM10 20a2 2 0 0 0 4 0',
  ]);

  /// [bell] struck through (board 112, notifications refused).
  static const bellOff = AppIconData([
    'M6 17h12l-1.5-2V11a4.5 4.5 0 0 0-9 0v4L6 17zM10 20a2 2 0 0 0 4 0'
        'M4 4l16 16',
  ]);

  /// The perfect streak's four-point sparkle (wireframe 83), filled.
  static const sparkle = AppIconData([
    'M12 2l2.4 7.6L22 12l-7.6 2.4L12 22l-2.4-7.6L2 12l7.6-2.4z',
  ], filled: true);

  /// The perfect streak's star before the counter (wireframe 83), filled.
  static const star = AppIconData([
    'M12 2l2.9 6.6 7.1.7-5.3 4.8 1.5 7-6.2-3.6-6.2 3.6 1.5-7L2 9.3l7.1-.7z',
  ], filled: true);

  /// The rating star (boards 170 to 180, RATE-3), drawn by `RatingStar`:
  /// the outline, and the fill under it when the star is on.
  static const _ratingStar =
      'M12 2.6l2.9 6.1 6.7.9-4.9 4.6 1.2 6.6L12 17.4l-5.9 3.4 1.2-6.6'
      '-4.9-4.6 6.7-.9z';
  static const ratingStar = AppIconData([_ratingStar], strokeWidth: 1.8);
  static const ratingStarFill = AppIconData([_ratingStar], filled: true);

  /// The record trophy (boards 104 to 109, PR-5 to PR-7).
  static const trophy = AppIconData([
    'M8 21h8M12 17v4M7 4h10v5a5 5 0 0 1-10 0V4zM17 5h3v2a3 3 0 0 1-3 3'
        'M7 5H4v2a3 3 0 0 0 3 3',
  ], strokeWidth: 2.2);
  static const clock = AppIconData(['M12 8v4l3 2'], circles: [(12, 12, 8)]);

  /// The stopwatch (boards 133 to 144, sprint 8): Stop's filled square,
  /// and the "Last set" clock (a 9 radius circle).
  static const stopSquare = AppIconData(['M7 7h10v10H7z'], filled: true);

  /// The Time card's cancel cross during the lead-in (board 183, sprint 9).
  static const holdCancel = AppIconData([
    'M7 7l10 10M17 7L7 17',
  ], strokeWidth: 3);
  static const lastSetClock = AppIconData(
    ['M12 8v4l3 2'],
    circles: [(12, 12, 9)],
  );

  /// The date/time button's calendar-clock, in three layers drawn on top of
  /// each other ([CalendarClockIcon]): the calendar, a filled disc that
  /// masks the calendar's corner, and the clock.
  static const calendarClockBack = AppIconData(
    ['M3 9.5h13M7 3v4M12 3v4'],
    rects: [(3, 5, 13, 13, 3)],
  );
  static const calendarClockMask = AppIconData(
    [],
    circles: [(17, 17, 4.5)],
    filled: true,
  );
  static const calendarClockFace = AppIconData(
    ['M17 14.8V17l1.6 1'],
    circles: [(17, 17, 4.5)],
  );

  /// The swipe hint H4 (wireframe 66): a 44 × 28 viewBox, so it is drawn
  /// with `AppIcon(size: 44, height: 28)`.
  static const swipe = AppIconData(
    ['M10 6L3 14l7 8M34 6l7 8-7 8'],
    rects: [(14, 5, 16, 18, 4)],
    grid: 44,
    strokeWidth: 2.2,
  );

  /// The first-set hint H1 (wireframe 65).
  static const info = AppIconData(
    ['M12 11v5M12 8h.01'],
    circles: [(12, 12, 9)],
  );

  /// The backup reminder H6 (wireframes 70, 71).
  static const download = AppIconData(['M12 4v11M7 10l5 5 5-5M5 20h14']);
}

/// The calendar-clock icon (wireframe 7): a calendar whose corner is
/// covered by a clock face filled with [maskColor].
class CalendarClockIcon extends StatelessWidget {
  const CalendarClockIcon({
    super.key,
    required this.maskColor,
    this.size = 22,
    this.strokeWidth = 1.9,
    this.color,
  });

  final Color maskColor;
  final double size;
  final double strokeWidth;
  final Color? color;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      AppIcon(
        AppIcons.calendarClockBack,
        size: size,
        strokeWidth: strokeWidth,
        color: color,
      ),
      AppIcon(AppIcons.calendarClockMask, size: size, color: maskColor),
      AppIcon(
        AppIcons.calendarClockFace,
        size: size,
        strokeWidth: strokeWidth,
        color: color,
      ),
    ],
  );
}

/// Draws an [AppIconData] at [size] in [color] (default: the ambient
/// `IconTheme` colour). Decorative: wrap the button, not the icon, in
/// semantics.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size = 22,
    this.height,
    this.color,
    this.strokeWidth,
  });

  final AppIconData icon;

  /// The width; the grid is scaled to it.
  final double size;

  /// For a viewBox that is not square (e.g. 44 × 28): the box's height.
  final double? height;
  final Color? color;

  /// Stroke width in grid units (as in the wireframe markup).
  final double? strokeWidth;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: height ?? size,
        child: CustomPaint(
          painter: _AppIconPainter(
            icon,
            color ?? IconTheme.of(context).color ?? context.tokens.text,
            strokeWidth ?? icon.strokeWidth,
          ),
        ),
      ),
    );
  }
}

class _AppIconPainter extends CustomPainter {
  _AppIconPainter(this.icon, this.color, this.strokeWidth);

  final AppIconData icon;
  final Color color;
  final double strokeWidth;

  static final _cache = Expando<Path>();

  static Path _pathFor(AppIconData icon) {
    final cached = _cache[icon];
    if (cached != null) return cached;
    final path = Path();
    for (final d in icon.paths) {
      writeSvgPathDataToPath(d, _PathProxy(path));
    }
    for (final (x, y, w, h, rx) in icon.rects) {
      path.addRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(rx)),
      );
    }
    for (final (cx, cy, r) in icon.circles) {
      path.addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));
    }
    return _cache[icon] = path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / icon.grid;
    canvas.scale(scale);
    final paint = Paint()
      ..color = color
      ..isAntiAlias = true;
    if (icon.filled) {
      paint.style = PaintingStyle.fill;
    } else {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
    }
    canvas.drawPath(_pathFor(icon), paint);
  }

  @override
  bool shouldRepaint(_AppIconPainter old) =>
      old.icon != icon || old.color != color || old.strokeWidth != strokeWidth;
}

class _PathProxy extends PathProxy {
  _PathProxy(this.path);
  final Path path;

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void close() => path.close();
}
