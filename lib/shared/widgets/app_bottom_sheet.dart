import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';

/// Opens a wireframe-style bottom sheet: `surface`, 1 px `line` top
/// border, radius 24 top, 40×4 drag handle, title (22/w700) and [child].
///
/// The sheet rises with the keyboard and scrolls when it does not fit.
/// (React analogy: a portal-rendered modal that resolves a promise.)
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
  double titleGap = 20,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => AppBottomSheet(
      title: title,
      titleGap: titleGap,
      child: builder(context),
    ),
  );
}

class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    super.key,
    required this.title,
    required this.child,
    this.titleGap = 20,
  });

  final String title;
  final Widget child;
  final double titleGap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
          border: Border(top: BorderSide(color: t.line)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpace.screen,
            14 + AppSize.border, // below the top border
            AppSpace.screen,
            28 + media.padding.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: t.lineStrong,
                    borderRadius: BorderRadius.circular(AppRadius.handle),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: context.text.detailTitle.copyWith(letterSpacing: 0),
                ),
              ),
              SizedBox(height: titleGap),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
