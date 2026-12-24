#!/usr/bin/env bash
# Open a route on the running emulator and save a screenshot.
#
#   bash .claude/skills/phase/scripts/shot.sh "/?profile=streak" home-streak
#   bash .claude/skills/phase/scripts/shot.sh "/settings?profile=base&theme=light" settings-light 10
#   bash .claude/skills/phase/scripts/shot.sh --crop 0:200 home-streak   # crop an existing shot (dp)
#
# Needs the screenshot build installed (docs/DEVICE_NOTES.md, "Screenshots"):
#   flutter build apk --debug -t lib/debug/main_debug.dart
# Saves D:/AndroidAVD/shots/<name>.png (full size, 1080 px wide) and
# <name>.small.png (half size: read this one first, it costs a quarter of the tokens).
# --crop y0:y1 cuts dp rows y0..y1 of the app area (below the status bar)
# from the full-size shot into <name>.crop.png, for checking small details.

OUT=D:/AndroidAVD/shots   # a Windows path: adb and python are Windows programs
DP=2.77        # px per dp on WorkoutTracker_390x844 (443 dpi)
STATUS_DP=34   # status bar height
mkdir -p "$OUT"
export MSYS_NO_PATHCONV=1   # Git Bash would rewrite /sdcard/... paths

ADB=$(command -v adb || echo "$(cygpath -u "${ANDROID_HOME:-$LOCALAPPDATA/Android/Sdk}")/platform-tools/adb.exe")

if [ "$1" = "--crop" ]; then
  range=$2; name=$3
  python - "$OUT/$name.png" "$OUT/$name.crop.png" "$range" "$DP" "$STATUS_DP" <<'EOF'
import sys
from PIL import Image
src, dst, rng, dp, status = sys.argv[1], sys.argv[2], sys.argv[3], float(sys.argv[4]), float(sys.argv[5])
y0, y1 = (float(v) for v in rng.split(":"))
img = Image.open(src)
img.crop((0, int((y0 + status) * dp), img.width, min(img.height, int((y1 + status) * dp)))).save(dst)
print(dst)
EOF
  exit
fi

route=${1:?route, e.g. "/?profile=base"}
name=${2:-shot}
wait=${3:-8}   # a debug build opens a route slowly the first time (JIT)

"$ADB" get-state > /dev/null 2>&1 || { echo "No emulator/device. Start it as docs/DEVICE_NOTES.md says (Emulator on D:)."; exit 1; }
"$ADB" shell cmd alarm set-timezone Europe/Berlin > /dev/null   # the seeder's zone
"$ADB" shell am start -n com.kaselyakbence.workouttracker/.MainActivity --es route "'$route'" > /dev/null
sleep "$wait"
"$ADB" shell screencap -p /sdcard/shot.png
"$ADB" pull /sdcard/shot.png "$OUT/$name.png" > /dev/null
python -c "
from PIL import Image
img = Image.open('$OUT/$name.png')
img.resize((img.width // 2, img.height // 2), Image.LANCZOS).save('$OUT/$name.small.png')
"
echo "$OUT/$name.small.png  (full size: $OUT/$name.png)"
