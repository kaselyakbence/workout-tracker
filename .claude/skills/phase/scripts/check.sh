#!/usr/bin/env bash
# Format, analyze and test with short output.
#
#   bash .claude/skills/phase/scripts/check.sh                 # whole suite
#   bash .claude/skills/phase/scripts/check.sh test/domain     # some tests only
#   bash .claude/skills/phase/scripts/check.sh --no-test       # format + analyze
#
# Prints one line per step, plus the analyzer issues and the failing tests.
# Full logs: build/check/{format,analyze,test}.log. Exit code 1 if any step fails.

cd "$(dirname "$0")/../../../.." || exit 2

# C: is nearly full: the Flutter test compiler needs a temp folder on D:.
export TMP='D:\AndroidAVD\tmp\flutter' TEMP='D:\AndroidAVD\tmp\flutter'
mkdir -p /d/AndroidAVD/tmp/flutter build/check

run_tests=1
if [ "$1" = "--no-test" ]; then run_tests=0; shift; fi
status=0

dart format . > build/check/format.log 2>&1
summary=$(grep -E '^Formatted' build/check/format.log | tail -1)
echo "format:  ${summary:-$(tail -1 build/check/format.log)}"
grep -E '^Formatted [^0-9]' build/check/format.log | head -20

if flutter analyze > build/check/analyze.log 2>&1; then
  echo "analyze: $(grep -E 'No issues found' build/check/analyze.log | head -1)"
else
  status=1
  echo "analyze: FAILED ($(grep -cE '^\s*(info|warning|error) ' build/check/analyze.log) issues)"
  grep -E '^\s*(info|warning|error) ' build/check/analyze.log | head -40
fi

if [ $run_tests = 1 ]; then
  if flutter test -r failures-only "$@" > build/check/test.log 2>&1; then
    echo "test:    $(grep -E 'All tests passed|tests passed' build/check/test.log | tail -1)"
  elif grep -q 'flutter has exited unexpectedly' build/check/test.log; then
    status=1
    echo "test:    TOOL CRASH, no tests ran:"
    grep -m1 'exited unexpectedly' build/check/test.log | cut -c1-300
    echo "         errno 5 on sqlite3.dll = another flutter test is running (one at a time); wait and retry."
    for f in $(grep -o 'flutter_0[0-9]*\.log' build/check/test.log | sort -u); do rm -f "$f"; done
  else
    status=1
    echo "test:    FAILED (first 150 lines; full log build/check/test.log)"
    grep -v 'github.com/flutter/flutter/issues' build/check/test.log | cut -c1-400 | head -150
    tail -3 build/check/test.log | cut -c1-400
  fi
fi

# A crashed or concurrent flutter test run leaves these behind (see CLAUDE.md).
ls flutter_0*.log > /dev/null 2>&1 && echo "note: flutter_0*.log crash files in the repo root; delete them"
exit $status
