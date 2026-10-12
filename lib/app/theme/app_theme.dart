import 'package:flutter/material.dart';

import 'app_text.dart';
import 'app_tokens.dart';

/// Builds the Material [ThemeData] for one mode from the tokens.
///
/// Material widgets (buttons, inputs, dialogs, sheets) pick their look up
/// from here, so feature code rarely needs to style them by hand.
ThemeData buildAppTheme(Brightness brightness) {
  final t = brightness == Brightness.dark ? AppTokens.dark : AppTokens.light;
  final text = AppText.from(t);

  final scheme = ColorScheme(
    brightness: brightness,
    primary: t.accent,
    onPrimary: t.onAccent,
    secondary: t.accent,
    onSecondary: t.onAccent,
    error: t.dangerText,
    onError: t.bg,
    surface: t.surface,
    onSurface: t.text,
    onSurfaceVariant: t.muted,
    outline: t.lineStrong,
    outlineVariant: t.line,
    surfaceContainerLowest: t.bg,
    surfaceContainerLow: t.surfaceDeep,
    surfaceContainer: t.surface,
    surfaceContainerHigh: t.surface,
    surfaceContainerHighest: t.raised,
    scrim: t.scrim,
  );

  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.button),
  );
  const buttonSize = Size(AppSize.minTouch, AppSize.primaryButtonHeight);

  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.input),
    borderSide: BorderSide(color: t.lineStrong),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: AppFonts.ui,
    scaffoldBackgroundColor: t.bg,
    canvasColor: t.bg,
    dividerColor: t.line,
    dividerTheme: DividerThemeData(color: t.line, thickness: 1, space: 1),
    splashFactory: InkSparkle.splashFactory,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    extensions: [t, text],
    textTheme: TextTheme(
      displaySmall: text.display,
      headlineSmall: text.screenTitle,
      titleLarge: text.detailTitle,
      titleMedium: text.cardTitle,
      bodyLarge: text.body,
      bodyMedium: text.body,
      bodySmall: text.secondary,
      labelLarge: text.button,
      labelMedium: text.caption,
      labelSmall: text.caption,
    ),
    iconTheme: IconThemeData(color: t.text, size: AppSize.icon),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: t.accent,
        foregroundColor: t.onAccent,
        disabledBackgroundColor: t.raised,
        disabledForegroundColor: t.mutedDim,
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: text.button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: t.text,
        minimumSize: buttonSize,
        shape: buttonShape,
        side: BorderSide(color: t.lineStrong),
        textStyle: text.button,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: t.text,
        minimumSize: const Size(AppSize.minTouch, AppSize.minTouch),
        textStyle: text.button,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.surface,
      hintStyle: text.body.copyWith(color: t.mutedDim),
      labelStyle: text.secondary,
      errorStyle: text.caption.copyWith(color: t.dangerText),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: 14,
      ),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: BorderSide(color: t.accent, width: 1.5),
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
      selectionColor: t.accent.withValues(alpha: 0.35),
      selectionHandleColor: t.accent,
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: t.surfaceDeep,
      scrimColor: t.scrim,
      width: AppSize.drawerWidth,
      shape: const RoundedRectangleBorder(),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.surface,
      modalBarrierColor: t.scrim,
      showDragHandle: true,
      dragHandleColor: t.lineDashed,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: t.surface,
      barrierColor: t.scrim,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.dialog),
        side: BorderSide(color: t.line),
      ),
      titleTextStyle: text.cardTitle,
      contentTextStyle: text.body.copyWith(color: t.muted),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: t.raised,
      contentTextStyle: text.body,
      actionTextColor: t.accentText,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: t.accent,
      foregroundColor: t.onAccent,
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
    progressIndicatorTheme: ProgressIndicatorThemeData(color: t.accent),
  );
}

/// Shorthand access to the tokens from any widget.
extension AppThemeContext on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
  AppText get text => Theme.of(this).extension<AppText>()!;
}
