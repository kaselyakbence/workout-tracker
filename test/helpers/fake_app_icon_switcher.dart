import 'package:workoutlog/app/services/app_icon_switcher.dart';
import 'package:workoutlog/domain/settings/appearance.dart';

/// Records the icon switches. `enabled: null` is a platform without icons
/// (the default in `pumpApp`, so existing tests never see the notice).
class FakeAppIconSwitcher implements AppIconSwitcher {
  FakeAppIconSwitcher([this.current]);

  ThemeId? current;
  final selected = <ThemeId>[];

  @override
  Future<ThemeId?> enabled() async => current;

  @override
  Future<void> select(ThemeId theme) async {
    selected.add(theme);
    current = theme;
  }
}
