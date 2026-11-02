import 'package:flutter/material.dart';

import '../../domain/settings/appearance.dart';
import 'app_text.dart';
import 'app_tokens.dart';

/// Builds the Material [ThemeData] for one palette: [theme] (THEME-1) in
/// one mode.
///
/// Every Material component the app uses is themed here so no default
/// Material 3 look leaks through; shared widgets in `shared/widgets` then
/// add the wireframe-specific shapes.
ThemeData buildAppTheme(
  Brightness brightness, {
  ThemeId theme = ThemeId.defaultValue,
}) {
  final t = AppTokens.of(theme, dark: brightness == Brightness.dark);
  final text = AppText.from(t);

  final scheme = ColorScheme(
    brightness: brightness,
    primary: t.primary,
    onPrimary: t.onPrimary,
    secondary: t.primary,
    onSecondary: t.onPrimary,
    error: t.dangerText,
    onError: t.bg,
    surface: t.surface,
    onSurface: t.text,
    onSurfaceVariant: t.muted,
    outline: t.border2,
    outlineVariant: t.border,
    surfaceContainerLowest: t.bg,
    surfaceContainerLow: t.surface,
    surfaceContainer: t.surface,
    surfaceContainerHigh: t.surface,
    surfaceContainerHighest: t.track,
    surfaceTint: Colors.transparent,
    scrim: t.scrim,
  );

  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.button),
  );
  const buttonSize = Size(AppSize.minTouch, AppSize.primaryButtonHeight);

  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.input),
    borderSide: BorderSide(color: t.border2),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: AppFonts.ui,
    scaffoldBackgroundColor: t.bg,
    canvasColor: t.bg,
    dividerColor: t.border,
    dividerTheme: DividerThemeData(color: t.border, thickness: 1, space: 1),
    splashFactory: InkRipple.splashFactory,
    highlightColor: t.text.withValues(alpha: 0.04),
    splashColor: t.text.withValues(alpha: 0.08),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    extensions: [t, text],
    textTheme: TextTheme(
      displaySmall: text.display,
      headlineSmall: text.screenTitle,
      titleLarge: text.detailTitle,
      titleMedium: text.rowTitle,
      bodyLarge: text.input,
      bodyMedium: text.body,
      bodySmall: text.secondary,
      labelLarge: text.buttonSecondary,
      labelMedium: text.fieldLabel,
      labelSmall: text.caption,
    ),
    iconTheme: IconThemeData(color: t.text, size: AppSize.icon),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: t.primary,
        foregroundColor: t.onPrimary,
        disabledBackgroundColor: t.track,
        disabledForegroundColor: t.muted,
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: text.button,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: t.text,
        minimumSize: buttonSize,
        shape: buttonShape,
        side: BorderSide(color: t.border2),
        textStyle: text.buttonSecondary,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: t.text,
        minimumSize: const Size(AppSize.minTouch, AppSize.minTouch),
        textStyle: text.buttonSecondary,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.surface,
      hintStyle: text.input.copyWith(color: t.muted),
      errorStyle: text.hint.copyWith(color: t.dangerText),
      // Text sits 15 dp in (14 + the 1 dp border, which takes space in the
      // wireframes). Material adds 4 dp inside outlined borders, hence 11.
      contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 15),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: BorderSide(color: t.primaryText, width: 1.5),
      ),
      errorBorder: inputBorder.copyWith(
        borderSide: BorderSide(color: t.dangerText),
      ),
      focusedErrorBorder: inputBorder.copyWith(
        borderSide: BorderSide(color: t.dangerText, width: 1.5),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: t.text,
      selectionColor: t.primary.withValues(alpha: 0.35),
      selectionHandleColor: t.primary,
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: t.surface,
      scrimColor: t.scrimAt(AppScrim.drawer),
      width: AppSize.drawerWidth,
      elevation: 0,
      shape: const RoundedRectangleBorder(),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      modalBackgroundColor: Colors.transparent,
      modalBarrierColor: t.scrimAt(AppScrim.sheet),
      elevation: 0,
      modalElevation: 0,
      showDragHandle: false,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.surface,
      barrierColor: t.scrimAt(AppScrim.dialog),
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.dialog),
        side: BorderSide(color: t.border),
      ),
      titleTextStyle: text.dialogTitle,
      contentTextStyle: text.body.copyWith(color: t.muted),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: t.track,
      contentTextStyle: text.body,
      actionTextColor: t.primaryText,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        side: BorderSide(color: t.border),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: t.primary,
      foregroundColor: t.onPrimary,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      sizeConstraints: const BoxConstraints.tightFor(
        width: AppSize.fab,
        height: AppSize.fab,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.fab),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: t.primary),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: t.track,
        borderRadius: BorderRadius.circular(AppRadius.soonTag),
        border: Border.all(color: t.border),
      ),
      textStyle: text.caption.copyWith(color: t.text),
    ),
    // Platform pickers are not wireframed; themed to the tokens.
    datePickerTheme: DatePickerThemeData(
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.dialog),
        side: BorderSide(color: t.border),
      ),
      headerBackgroundColor: t.surface,
      headerForegroundColor: t.text,
      headerHeadlineStyle: text.detailTitle,
      headerHelpStyle: text.fieldLabel,
      dividerColor: t.border,
      weekdayStyle: text.caption,
      dayStyle: text.body,
      dayForegroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled)
            ? t.muted
            : s.contains(WidgetState.selected)
            ? t.onPrimary
            : t.text,
      ),
      dayBackgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.primary : null,
      ),
      todayForegroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.onPrimary : t.primaryText,
      ),
      todayBackgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.primary : null,
      ),
      todayBorder: BorderSide(color: t.primaryText),
      yearForegroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.onPrimary : t.text,
      ),
      yearBackgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.primary : null,
      ),
      cancelButtonStyle: TextButton.styleFrom(foregroundColor: t.text),
      confirmButtonStyle: TextButton.styleFrom(foregroundColor: t.primaryText),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: t.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.dialog),
        side: BorderSide(color: t.border),
      ),
      dialBackgroundColor: t.track,
      dialHandColor: t.primary,
      dialTextColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.onPrimary : t.text,
      ),
      hourMinuteColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.primary : t.track,
      ),
      hourMinuteTextColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.onPrimary : t.text,
      ),
      hourMinuteShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.iconButton),
      ),
      dayPeriodColor: WidgetStateColor.resolveWith(
        (s) =>
            s.contains(WidgetState.selected) ? t.primary : Colors.transparent,
      ),
      dayPeriodTextColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.selected) ? t.onPrimary : t.text,
      ),
      dayPeriodBorderSide: BorderSide(color: t.border2),
      entryModeIconColor: t.muted,
      helpTextStyle: text.fieldLabel,
      cancelButtonStyle: TextButton.styleFrom(foregroundColor: t.text),
      confirmButtonStyle: TextButton.styleFrom(foregroundColor: t.primaryText),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll(t.border2),
    ),
  );
}

/// Shorthand access to the tokens from any widget.
extension AppThemeContext on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
  AppText get text => Theme.of(this).extension<AppText>()!;
}
