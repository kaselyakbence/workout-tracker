import 'dart:async';
import 'dart:ui';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every enabled node announced as a button must also expose a tap action,
/// or TalkBack reads "button" but a double-tap does nothing. A `Semantics`
/// wrapper with `excludeSemantics: true` drops its child's action unless it
/// passes `onTap` itself (found in the Phase 8 TalkBack check).
const AccessibilityGuideline activatableButtonGuideline =
    _ActivatableButtonGuideline();

class _ActivatableButtonGuideline extends AccessibilityGuideline {
  const _ActivatableButtonGuideline();

  @override
  String get description => 'Enabled buttons expose a tap action';

  @override
  FutureOr<Evaluation> evaluate(WidgetTester tester) {
    var result = const Evaluation.pass();
    bool visit(SemanticsNode node) {
      final data = node.getSemanticsData();
      final button = data.flagsCollection.isButton;
      final disabled = data.flagsCollection.isEnabled == Tristate.isFalse;
      if (button &&
          !disabled &&
          !node.isMergedIntoParent &&
          !data.hasAction(SemanticsAction.tap)) {
        result += Evaluation.fail(
          'Button "${data.label}" has no tap action: $node\n',
        );
      }
      node.visitChildren(visit);
      return true;
    }

    for (final view in tester.binding.renderViews) {
      final root = view.owner?.semanticsOwner?.rootSemanticsNode;
      if (root != null) visit(root);
    }
    return result;
  }
}
