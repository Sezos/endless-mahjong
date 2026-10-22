# Sourced by the release scripts. Install attribution (Singular, D15): when Badral has created the Singular
# account (ClickUp task 12), ~/.config/endless-mahjong/singular.env holds SINGULAR_SDK_KEY and
# SINGULAR_SDK_SECRET (mode 600, never printed, never in the repo). Without it the build ships with attribution
# switched off. Sets SINGULAR_DEFINES (an array of --dart-define flags) and prints only on/off.
SINGULAR_DEFINES=()
SINGULAR_ENV="${EM_SINGULAR_ENV:-$HOME/.config/endless-mahjong/singular.env}"
if [ -f "$SINGULAR_ENV" ]; then
  # shellcheck disable=SC1090
  SINGULAR_SDK_KEY=$(sed -n 's/^SINGULAR_SDK_KEY=//p' "$SINGULAR_ENV")
  SINGULAR_SDK_SECRET=$(sed -n 's/^SINGULAR_SDK_SECRET=//p' "$SINGULAR_ENV")
  if [ -n "$SINGULAR_SDK_KEY" ] && [ -n "$SINGULAR_SDK_SECRET" ]; then
    SINGULAR_DEFINES=(--dart-define=EM_SINGULAR_KEY="$SINGULAR_SDK_KEY" --dart-define=EM_SINGULAR_SECRET="$SINGULAR_SDK_SECRET")
  fi
  unset SINGULAR_SDK_KEY SINGULAR_SDK_SECRET
fi
if [ ${#SINGULAR_DEFINES[@]} -gt 0 ]; then echo "== attribution: Singular on"; else echo "== attribution: off (no $SINGULAR_ENV)"; fi
