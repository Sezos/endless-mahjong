#!/bin/bash
# Screenshot capture on simulators: tools/capture.sh <out-dir> <label> [start]
# start: level:N (default level:2) or home. Boots iPhone 17 and iPad Pro 13-inch (M5), installs a fresh muted build,
# and saves <out-dir>/<label>-iphone.png and <label>-ipad.png.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
OUT="${1:?out dir}"; LABEL="${2:?label}"; START="${3:-level:2}"
mkdir -p "$OUT" Builds/logs
DEVICES=("iPhone 17:iphone" "iPad Pro 13-inch (M5):ipad")
for entry in "${DEVICES[@]}"; do
  name="${entry%%:*}"; tag="${entry##*:}"
  udid=$(xcrun simctl list devices available | grep -F "    $name (" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
  [ -n "$udid" ] || { echo "no simulator named $name"; exit 2; }
  xcrun simctl boot "$udid" 2>/dev/null || true
  xcrun simctl uninstall "$udid" dev.badral.endlessmahjong 2>/dev/null || true
  log="Builds/logs/capture-$tag.log"
  flutter run -d "$udid" --dart-define=MUTED=true --dart-define=EM_START=$START > "$log" 2>&1 &
  pid=$!
  for i in $(seq 1 100); do sleep 3; grep -q "Flutter run key commands" "$log" && break; kill -0 $pid 2>/dev/null || { echo "flutter run exited (see $log)"; exit 3; }; done
  sleep 6
  xcrun simctl io "$udid" screenshot "$OUT/$LABEL-$tag.png" >/dev/null
  kill $pid 2>/dev/null || true; wait $pid 2>/dev/null || true
  grep -q "EXCEPTION" "$log" && { echo "exception during $tag run (see $log)"; exit 4; }
  echo "captured $OUT/$LABEL-$tag.png"
done
