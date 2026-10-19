import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../domain/cardio.dart';
import '../../domain/models/models.dart';
import '../cardio_text.dart';

/// A cardio session's stacked label/value rows (wireframe 29 History,
/// CARDIO-7, CARDIO-8, CARDIO-11): each at least 36 high with a hairline
/// above, a 96 dp muted label (14) and the value in mono 15. Used by the
/// History tab, History (all), Home and the Unfinished sheet.
class CardioSessionRows extends ConsumerWidget {
  const CardioSessionRows({
    super.key,
    required this.data,
    required this.fields,
    this.withEmpty = true,
    this.withDuration = true,
    this.minHeight = 36,
  });

  final CardioData data;
  final List<CardioField> fields;

  /// Visible fields without a value show `–` (History); off elsewhere.
  final bool withEmpty;

  /// Off where a title already shows the duration (the Unfinished sheet).
  final bool withDuration;
  final double minHeight;

  static const labelWidth = 96.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final text = context.text;
    final cardio = ref.watch(cardioTextProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final r in CardioRows.of(data, fields, withEmpty: withEmpty))
          if (withDuration || r.field != null)
            MergeSemantics(
              child: Container(
                // CSS content-box: the min-height excludes the top border.
                constraints: BoxConstraints(
                  minHeight: minHeight + AppSize.border,
                ),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: t.hairline)),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: labelWidth,
                      child: Text(cardio.row(r).label, style: text.inlineMuted),
                    ),
                    Expanded(
                      child: Text(cardio.row(r).value, style: text.monoSet),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
