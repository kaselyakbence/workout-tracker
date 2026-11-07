import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../shared/widgets/app_icon.dart';
import '../hints/hint_providers.dart';
import 'import_export/show_import_export.dart';

/// Tools (wireframe 6): a two-column grid of tiles for Calendar, Weight,
/// Statistics (sprint 3, STATS-1), Records (sprint 7, PR-10, board 108),
/// History and Import / Export (FIX-32), whose subtitle is the last
/// export's age (BKP-6).
class ToolsScreen extends ConsumerWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lastExport = ref.watch(lastExportProvider);
    // Import / Export's subtitle is the export age (BKP-6); blank (one line
    // high) for the frame the state takes to load.
    final exportAge = lastExport.hasValue
        ? Strings.lastExportedTile(lastExport.value?.age)
        : '';
    final tiles = [
      (AppIcons.calendar, 2.2, () => context.push(Routes.toolsCalendar), null),
      (AppIcons.scale, 2.2, () => context.push(Routes.toolsWeight), null),
      (
        AppIcons.statistics,
        2.4,
        () => context.push(Routes.toolsStatistics),
        null,
      ),
      (AppIcons.trophy, 2.2, () => context.push(Routes.toolsRecords), null),
      (AppIcons.history, 2.2, () => context.push(Routes.toolsHistory), null),
      (AppIcons.importExport, 2.2, () => showImportExport(context), exportAge),
    ];
    final rows = (tiles.length / 2).ceil();
    // The body of the main pager's Tools page (no +, NAV-24).
    return ListView(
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
                            subtitle:
                                tiles[row * 2 + col].$4 ??
                                Strings.tools[row * 2 + col].subtitle,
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
      side: BorderSide(color: t.border),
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
                        color: t.primary,
                        borderRadius: BorderRadius.circular(AppRadius.button),
                      ),
                      alignment: Alignment.center,
                      child: AppIcon(
                        icon,
                        size: 24,
                        strokeWidth: strokeWidth,
                        color: t.onPrimary,
                      ),
                    ),
                    // The board has none (space-between in a 150 dp tile);
                    // 4 dp keeps them apart when the text grows (BKP-6's
                    // subtitle wraps, 1.3x) and the tile stays 150 dp.
                    const SizedBox(height: AppSpace.xxs),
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
