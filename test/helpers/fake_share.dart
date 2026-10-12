import 'package:workoutlog/app/services/share_service.dart';

/// Records shared text instead of opening the system share sheet.
class FakeShareService implements ShareService {
  final shared = <String>[];

  @override
  Future<void> shareText(String text, {String? subject}) async =>
      shared.add(text);
}
