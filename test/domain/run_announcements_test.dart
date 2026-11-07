import 'package:flutter_test/flutter_test.dart';
import 'package:workoutlog/domain/run_announcements.dart';

/// Sprint 7, X3: a record announced in a run is not announced again when
/// the exercise is reopened and finished again (RUN-15).
void main() {
  const top = (entryId: 'e1', kind: 'heaviest', value: 100.0);
  const reps = (entryId: 'e1', kind: 'mostReps', value: 12.0);

  test('the first finish announces everything it found', () {
    final a = RunAnnouncements.empty.forRun('run1');
    expect(a.fresh([top, reps]), [top, reps]);
  });

  test('finishing the reopened session again does not repeat a record', () {
    final a = RunAnnouncements.empty.forRun('run1').remember([top, reps]);
    expect(a.fresh([top, reps]), isEmpty);
  });

  test('a better value after the reopen is a new announcement', () {
    final a = RunAnnouncements.empty.forRun('run1').remember([top]);
    const better = (entryId: 'e1', kind: 'heaviest', value: 102.5);
    expect(a.fresh([better]), [better]);
  });

  test('the same record of another session is announced', () {
    final a = RunAnnouncements.empty.forRun('run1').remember([top]);
    const other = (entryId: 'e2', kind: 'heaviest', value: 100.0);
    expect(a.fresh([other]), [other]);
  });

  test('a new run starts with an empty memory; the same run keeps it', () {
    final a = RunAnnouncements.empty.forRun('run1').remember([top]);
    expect(a.forRun('run1').fresh([top]), isEmpty);
    expect(a.forRun('run2').fresh([top]), [top]);
  });

  test('outside a run nothing is remembered (one sheet per finish)', () {
    final a = RunAnnouncements.empty.forRun(null).remember([top]);
    expect(a.fresh([top]), [top]);
  });
}
