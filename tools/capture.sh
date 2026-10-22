#!/bin/bash
# Screenshot capture on simulators: tools/capture.sh <out-dir> <label> [starts]
# starts: comma-separated harness starts (lib/app/screenshot_harness.dart), default level:2.
# For each start, installs a fresh muted build on iPhone 17 and iPad Pro 13-inch (M5) and saves
# <out-dir>/<label>-<start>-iphone.png and -ipad.png (':' in a start becomes '-').
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
OUT="${1:?out dir}"; LABEL="${2:?label}"; STARTS="${3:-level:2}"
mkdir -p "$OUT" Builds/logs

udid_of() { xcrun simctl list devices available | grep -F "    $1 (" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/'; }

shoot() { # <device name> <tag> <start>
  local name="$1" tag="$2" start="$3" udid log pid file
  udid=$(udid_of "$name"); [ -n "$udid" ] || { echo "no simulator named $name"; return 2; }
  xcrun simctl boot "$udid" 2>/dev/null || true
  # Store-clean status bar (Apple's own screenshots use 9:41 and a full battery).
  xcrun simctl status_bar "$udid" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 \
    --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100 2>/dev/null || true
  xcrun simctl uninstall "$udid" dev.badral.endlessmahjong 2>/dev/null || true
  log="Builds/logs/capture-$tag.log"
  flutter run -d "$udid" --dart-define=MUTED=true --dart-define=EM_START="$start" ${EM_ADS:+--dart-define=EM_ADS=$EM_ADS} ${EM_THEME:+--dart-define=EM_THEME=$EM_THEME} ${EM_STYLE:+--dart-define=EM_STYLE=$EM_STYLE} ${EM_TIMES:+--dart-define=EM_TIMES=$EM_TIMES} > "$log" 2>&1 &
  pid=$!
  for i in $(seq 1 120); do sleep 2; grep -q "Flutter run key commands" "$log" && break; kill -0 $pid 2>/dev/null || { echo "flutter run exited on $tag (see $log)"; return 3; }; done
  sleep 5
  file="$OUT/$LABEL-${start//:/-}-$tag.png"
  xcrun simctl io "$udid" screenshot "$file" >/dev/null 2>&1
  kill $pid 2>/dev/null || true; wait $pid 2>/dev/null || true
  if grep -q "EXCEPTION" "$log"; then echo "exception on $tag $start (see $log)"; return 4; fi
  echo "captured $file"
}

IFS=',' read -ra LIST <<< "$STARTS"
# One device at a time: parallel flutter runs share build/ios and their Xcode builds collide.
# EM_DEVICES=iphone|ipad limits the run to one device (default: both).
for start in "${LIST[@]}"; do
  [ "${EM_DEVICES:-both}" = ipad ] || shoot "iPhone 17" iphone "$start"
  [ "${EM_DEVICES:-both}" = iphone ] || shoot "iPad Pro 13-inch (M5)" ipad "$start"
done
