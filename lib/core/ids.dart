import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// A new random UUID v4, used for every primary key (DATA_MODEL
/// "Conventions"). Client-side ids make export/import idempotent.
String newId() => _uuid.v4();
