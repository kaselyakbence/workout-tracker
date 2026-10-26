import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_scaffold.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../../domain/presets.dart';
import '../../shared/entry_time_pickers.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_checkbox.dart';
import '../../shared/widgets/icon_square_button.dart';
import '../first_run/first_run_progress.dart';
import 'preset_preview_dialog.dart';

/// What exists now, for the pack counts (PRE-4, PRE-11).
final presetInventoryProvider = StreamProvider.autoDispose<PresetInventory>(
  (ref) => ref.watch(presetRepositoryProvider).watchInventory(),
);

/// The pack picker: Load presets (63, from Settings or an empty page:
/// Review, then the preview dialog) or, in the first-run flow, Choose
/// presets (62: "Add N items" loads straight away and goes Home, PRE-10).
class PresetPacksScreen extends ConsumerStatefulWidget {
  const PresetPacksScreen({super.key, this.firstRun = false});

  final bool firstRun;

  @override
  ConsumerState<PresetPacksScreen> createState() => _PresetPacksScreenState();
}

class _PresetPacksScreenState extends ConsumerState<PresetPacksScreen> {
  /// `null` until the user changes a tick: the defaults follow the data.
  Set<PresetPack>? _ticked;
  bool _busy = false;

  void _toggle(Set<PresetPack> ticked, PresetPack pack) =>
      setState(() => _ticked = PresetRules.toggle(_ticked ?? ticked, pack));

  Future<void> _submit(Set<PresetPack> ticked, PresetPlan plan) async {
    if (!widget.firstRun && !await showPresetPreview(context, plan)) return;
    if (!mounted) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final added = await ref.read(presetRepositoryProvider).load(ticked);
      if (!mounted) return;
      if (widget.firstRun) {
        context.go(Routes.home);
      } else {
        // PRE-12 (proposed): a short confirmation where the user came from.
        AppScaffold.popOrHome(context);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(Strings.presetsAdded(added))));
      }
    } on Object {
      if (!mounted) return;
      setState(() => _busy = false);
      showAppSnack(context, Strings.presetsFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final firstRun = widget.firstRun;
    final inventory = ref.watch(presetInventoryProvider).value;
    final ticked =
        _ticked ??
        (inventory == null
            ? const <PresetPack>{}
            : PresetRules.initial(inventory));
    final plan = inventory == null ? null : PresetRules.plan(ticked, inventory);
    return AppScaffold(
      title: firstRun ? '' : Strings.loadPresets,
      titleWidget: firstRun ? const FirstRunProgress(step: 3) : null,
      leading: AppBarLeading.back,
      leadingStyle: firstRun ? IconSquareStyle.plain : IconSquareStyle.filled,
      // The header's 44 dp spacer on the right, after its 8 dp gap (62).
      actions: firstRun
          ? const [SizedBox(width: AppSpace.xs + AppSize.iconButton)]
          : const [],
      body: inventory == null
          ? const SizedBox.shrink()
          : ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpace.screen,
                firstRun ? AppSpace.xs : AppSpace.xxs,
                AppSpace.screen,
                AppSpace.xl,
              ),
              children: [
                if (firstRun) ...[
                  Semantics(
                    header: true,
                    child: Text(
                      Strings.presetsFirstRunTitle,
                      style: text.flowTitle,
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                ],
                Text(
                  firstRun
                      ? Strings.presetsFirstRunIntro
                      : Strings.presetsIntro,
                  style: text.bodyMuted,
                ),
                const SizedBox(height: AppSpace.xl),
                for (final pack in PresetPack.values) ...[
                  if (pack != PresetPack.values.first)
                    const SizedBox(height: AppSpace.md),
                  _PackRow(
                    pack: pack,
                    count: PresetRules.count(pack, inventory),
                    ticked: ticked.contains(pack),
                    locked: PresetRules.isLocked(ticked, pack),
                    firstRun: firstRun,
                    onTap: () => _toggle(ticked, pack),
                  ),
                ],
              ],
            ),
      bottomBar: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.md,
          AppSpace.screen,
          28 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: AppButton.primary(
          label: firstRun ? Strings.addItems(plan?.items ?? 0) : Strings.review,
          height: AppSize.emptyButtonHeight,
          expand: true,
          onPressed: plan != null && ticked.isNotEmpty && !_busy
              ? () => _submit(ticked, plan)
              : null,
        ),
      ),
    );
  }
}

/// One pack (62, 63): a `surface` card, radius 18, padding 16, with a
/// 1.5 dp `accentText` outline when ticked (else 1 dp `line`), the
/// checkbox, the name and its count, a description and, while Routines
/// needs it, the "Needed by Routines" tag (PRE-2).
class _PackRow extends StatelessWidget {
  const _PackRow({
    required this.pack,
    required this.count,
    required this.ticked,
    required this.locked,
    required this.firstRun,
    required this.onTap,
  });

  final PresetPack pack;
  final PackCount count;
  final bool ticked;
  final bool locked;
  final bool firstRun;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final text = context.text;
    final about = !firstRun && count.existing > 0
        ? Strings.presetPackExisting(pack, count.total, count.existing)
        : Strings.presetPackAbout(pack, firstRun: firstRun);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.tile),
      side: ticked
          ? BorderSide(color: t.accentText, width: AppSize.accentOutline)
          : BorderSide(color: t.line),
    );
    return MergeSemantics(
      child: Semantics(
        checked: ticked,
        enabled: !locked,
        child: Material(
          color: t.surface,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: locked ? null : onTap,
            child: Padding(
              // Border-box: the outline sits inside the 16 dp padding.
              padding: EdgeInsets.all(
                AppSpace.lg + (ticked ? AppSize.accentOutline : AppSize.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: AppCheckbox(checked: ticked),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(
                              child: Text(
                                Strings.presetPack(pack),
                                style: text.cardTitle,
                              ),
                            ),
                            const SizedBox(width: AppSpace.xs),
                            Text(
                              firstRun
                                  ? Strings.presetPackSize(pack, count.total)
                                  : Strings.presetNew(count.fresh),
                              style: text.monoRank,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.xxs),
                        Text(about, style: text.smallNote),
                        if (locked) ...[
                          const SizedBox(height: AppSpace.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 3,
                              horizontal: 9,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                AppRadius.presetTag,
                              ),
                              border: Border.all(color: t.lineStrong),
                            ),
                            child: Text(
                              Strings.neededByRoutines,
                              style: text.caption.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
