import '../core/strings.dart';
import '../domain/errors.dart';

/// The inline message for a failed name save (EX-2, EX-10), or `null` when
/// [error] is not a name problem (callers rethrow those).
String? nameErrorMessage(Object error, {required int maxLength}) =>
    switch (error) {
      InvalidNameException(:final error) => Strings.nameError(error, maxLength),
      DuplicateNameException(:final clashesWithHidden) => Strings.duplicateName(
        hidden: clashesWithHidden,
      ),
      _ => null,
    };
