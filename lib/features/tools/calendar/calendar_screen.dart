import 'package:flutter/material.dart';

import '../../../app/app_scaffold.dart';
import '../../../core/strings.dart';
import '../../../shared/widgets/placeholder_body.dart';

/// Placeholder until its phase in MVP_PLAN.md is built.
class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppScaffold(
      title: Strings.titleCalendar,
      leading: AppBarLeading.back,
      detailTitle: true,
      body: PlaceholderBody(),
    );
  }
}
