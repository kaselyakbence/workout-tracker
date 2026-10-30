import 'package:flutter/material.dart';

import '../../app/app_scaffold.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/strings.dart';

/// Legal notice (PRIV-3, not wireframed): bundled text, reached from
/// Settings > About only while `AppInfo.showLegalNotice` is on.
class LegalNoticeScreen extends StatelessWidget {
  const LegalNoticeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: Strings.legalNotice,
      leading: AppBarLeading.back,
      leadingSemanticLabel: Strings.backToSettings,
      detailTitle: true,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.xxs,
          AppSpace.screen,
          AppSpace.xl,
        ),
        children: [Text(Strings.legalNoticeBody, style: context.text.body)],
      ),
    );
  }
}
