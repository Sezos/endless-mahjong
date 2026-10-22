#!/bin/bash
# Installs (or reinstalls) the three routine agents for this user (phase-2 brief 3F): daily 12:00 UB, weekly
# Monday 10:00 UB, monthly on the 25th at 12:30 UB (the Mac's clock is UB, UTC+8). A missed run (Mac asleep) runs
# at the next wake. Agents run tools/routine-<name>.sh in dry run; nothing writes to an ad platform.
#   tools/install-routines.sh            install and load all three
#   tools/install-routines.sh --remove   unload and remove them
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
AGENTS="$HOME/Library/LaunchAgents"; LOGS="$HOME/Library/Logs/endless-mahjong"
mkdir -p "$AGENTS" "$LOGS"
DOMAIN="gui/$(id -u)"
for name in daily weekly monthly; do
  label="dev.badral.endless-mahjong.$name"; plist="$AGENTS/$label.plist"
  launchctl bootout "$DOMAIN/$label" 2>/dev/null || true
  if [ "${1:-}" = --remove ]; then rm -f "$plist"; echo "removed $label"; continue; fi
  case $name in
    daily)   when='<dict><key>Hour</key><integer>12</integer><key>Minute</key><integer>0</integer></dict>' ;;
    weekly)  when='<dict><key>Weekday</key><integer>1</integer><key>Hour</key><integer>10</integer><key>Minute</key><integer>0</integer></dict>' ;;
    monthly) when='<dict><key>Day</key><integer>25</integer><key>Hour</key><integer>12</integer><key>Minute</key><integer>30</integer></dict>' ;;
  esac
  cat > "$plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$label</string>
  <key>ProgramArguments</key><array><string>/bin/bash</string><string>$ROOT/tools/routine-$name.sh</string></array>
  <key>StartCalendarInterval</key>$when
  <key>EnvironmentVariables</key><dict>
    <key>PATH</key><string>$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string>
  </dict>
  <key>WorkingDirectory</key><string>$ROOT</string>
  <key>StandardOutPath</key><string>$LOGS/$name.log</string>
  <key>StandardErrorPath</key><string>$LOGS/$name.log</string>
  <key>ProcessType</key><string>Background</string>
</dict>
</plist>
PLIST
  plutil -lint "$plist" >/dev/null
  launchctl bootstrap "$DOMAIN" "$plist"
  echo "loaded $label"
done
