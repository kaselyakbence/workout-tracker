import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';
import '../../core/time.dart';
import 'date_time_chips.dart';

/// A From / "to" / To row of date chips (wireframes 9, 11). Picking keeps
/// `from ≤ to ≤ today`; [onChanged] gets the new range.
class DateRangeChips extends StatelessWidget {
  const DateRangeChips({
    super.key,
    required this.from,
    required this.to,
    required this.today,
    required this.format,
    required this.onChanged,
  });

  final LocalDate from;
  final LocalDate to;
  final LocalDate today;
  final String Function(LocalDate) format;
  final void Function(LocalDate from, LocalDate to) onChanged;

  static DateTime _picker(LocalDate d) => DateTime(d.year, d.month, d.day);

  Future<void> _pickFrom(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _picker(from),
      firstDate: DateTime(2000),
      lastDate: _picker(to),
    );
    if (picked != null) onChanged(LocalDate.fromDateTime(picked), to);
  }

  Future<void> _pickTo(BuildContext context) async {
    final last = today.compareTo(from) < 0 ? from : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: _picker(to.compareTo(last) > 0 ? last : to),
      firstDate: _picker(from),
      lastDate: _picker(last),
    );
    if (picked != null) onChanged(from, LocalDate.fromDateTime(picked));
  }

  @override
  Widget build(BuildContext context) {
    final fromText = format(from);
    final toText = format(to);
    return Row(
      children: [
        Expanded(
          child: DateChip(
            text: fromText,
            semanticLabel: Strings.rangeFrom(fromText),
            onTap: () => _pickFrom(context),
          ),
        ),
        const SizedBox(width: AppSpace.xs),
        ExcludeSemantics(
          child: Text(Strings.rangeTo, style: context.text.inlineMuted),
        ),
        const SizedBox(width: AppSpace.xs),
        Expanded(
          child: DateChip(
            text: toText,
            semanticLabel: Strings.rangeUntil(toText),
            onTap: () => _pickTo(context),
          ),
        ),
      ],
    );
  }
}
