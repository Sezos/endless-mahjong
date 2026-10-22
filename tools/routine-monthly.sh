#!/bin/bash
# launchd entry for the monthly routine (phase-2 brief 3F; agent dev.badral.endless-mahjong.monthly, see
# tools/install-routines.sh). Runs from the repo in dry run; push and ClickUp only with EM_ROUTINE_FLAGS=--publish,
# which waits for Badral's yes. Output goes to ~/Library/Logs/endless-mahjong/monthly.log; secrets are never printed.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
echo "== $(date -u '+%Y-%m-%d %H:%M UTC') monthly routine"
exec tools/python.sh tools/routine.py monthly ${EM_ROUTINE_FLAGS:-}
