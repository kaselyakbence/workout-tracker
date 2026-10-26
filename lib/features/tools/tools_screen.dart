import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../shared/widgets/app_icon.dart';
import 'import_export/show_import_export.dart';

/// Tools (wireframe 6): a two-column grid of tiles for Calendar, Weight,
/// Statistics (sprint 3, STATS-1), History and Import / Export (FIX-32).
class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tiles = [
      (AppIcons.calendar, 2.2, () => context.push(Routes.toolsCalendar)),
      (AppIcons.scale, 2.2, () => context.push(Routes.toolsWeight)),
      (AppIcons.statistics, 2.4, () => context.push(Routes.toolsStatistics)),
      (AppIcons.history, 2.2, () => context.push(Routes.toolsHistory)),
      (AppIcons.importExport, 2.2, () => showImportExport(context)),
    ];
    final rows = (tiles.length / 2).ceil();
    return AppScaffold(
      title: Strings.navTools,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.xs,
          AppSpace.screen,
          AppSpace.screen,
        ),
        children: [
          for (var row = 0; row < rows; row++) ...[
            if (row > 0) const SizedBox(height: AppSpace.md),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var col = 0; col < 2; col++) ...[
                    if (col > 0) const SizedBox(width: AppSpace.md),
                    Expanded(
                      // An odd last tile keeps its grid cell (half width).
                      child: row * 2 + col < tiles.length
                          ? _ToolTile(
                              icon: tiles[row * 2 + col].$1,
                              title: Strings.tools[row * 2 + col].title,
                              subtitle: Strings.tools[row * 2 + col].subtitle,
                              strokeWidth: tiles[row * 2 + col].$2,
                              onTap: tiles[row * 2 + col].$3,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A tool tile: 48 dp accent icon square on top, title and subtitle at the
/// bottom; at least 150 high, padding 16, radius 20.
class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.strokeWidth,
    required this.onTap,
  });

  final AppIconData icon;
  final String title;
  final String subtitle;

  /// The glyph's stroke as drawn (2.2; Statistics 2.4).
  final double strokeWidth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.toolTile),
      side: BorderSide(color: t.line),
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: t.surface,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 150),
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.lg + AppSize.border),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: t.accent,
                        borderRadius: BorderRadius.circular(AppRadius.button),
                      ),
                      alignment: Alignment.center,
                      child: AppIcon(
                        icon,
                        size: 24,
                        strokeWidth: strokeWidth,
                        color: t.onAccent,
                      ),
                    ),
                    const SizedBox(height: AppSpace.md),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: text.entryTitle),
                        const SizedBox(height: 2),
                        Text(subtitle, style: text.secondary),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
