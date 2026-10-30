import 'package:workoutlog/app/services/link_opener.dart';

/// Records the links the app asked to open.
class FakeLinkOpener implements LinkOpener {
  FakeLinkOpener({this.succeeds = true});

  final bool succeeds;
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return succeeds;
  }
}
