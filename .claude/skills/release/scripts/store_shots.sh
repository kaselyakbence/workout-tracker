#!/usr/bin/env bash
# Rebuilds the Play listing graphics (docs/store/listing/) from fresh captures,
# then lists the files that changed. Captures are deterministic, so an
# unchanged screen gives an identical PNG and git shows nothing for it.
#
#   bash .claude/skills/release/scripts/store_shots.sh
#
# Runs flutter test: nothing else may run flutter test or a build meanwhile.
set -euo pipefail
cd "$(dirname "$0")/../../../.."

export TMP='D:\AndroidAVD\tmp\flutter' TEMP='D:\AndroidAVD\tmp\flutter'
CAP=/d/AndroidAVD/tmp/store
rm -rf "$CAP"
mkdir -p "$CAP/cobalt" "$CAP/blush" "$CAP/forest" "$CAP/neon"

capture() { # palette, test-name regex
  CAPTURE_UNITS=metric CAPTURE_PALETTE="$1" CAPTURE_DIR="D:\\AndroidAVD\\tmp\\store\\$1" \
    flutter test test/fidelity/capture_test.dart --name "$2" 2>&1 | tail -1
}
# The screens store_assets.py uses: keep both lists in step.
capture cobalt '^(log|graph|home, unfinished sheet, discard|routines 31 to 38|tools, history all, calendar|sprint 3: statistics 39|cardio activity tabs) \(dark'
capture blush '^home, unfinished sheet, discard \(light'
capture forest '^home, unfinished sheet, discard \(light'
capture neon '^home, unfinished sheet, discard \(dark'
rm -f flutter_0*.log

python docs/store/store_assets.py "D:/AndroidAVD/tmp/store" docs/store/listing
echo "--- changed graphics (re-upload these in Play Console):"
git status --short -- docs/store/listing | sed 's/^/  /'
[ -z "$(git status --short -- docs/store/listing)" ] && echo "  none"
