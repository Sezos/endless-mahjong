#!/bin/bash
# Publishes site/ to https://mahjong.badral.dev/ (nginx on ph, behind Cloudflare). Approved by Badral on 18 Oct 2026.
# Fills SUPPORT_EMAIL and DATE_EFFECTIVE from tools/site.env; a page that still has a placeholder is held back
# (not uploaded) and named. Then checks every published file byte for byte against what was sent.
# The nginx site itself is tools/nginx/mahjong.badral.dev.conf, installed once; certbot owns its HTTPS part.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
HOST="${EM_SITE_HOST:-ph}"; DEST=/var/www/mahjong; URL=https://mahjong.badral.dev
tools/python.sh -m unittest tools/test_site.py >/dev/null 2>&1 || { echo "site tests fail: tools/python.sh -m unittest tools/test_site.py"; exit 4; }
set -a; . tools/site.env; set +a
OUT=$(mktemp -d); trap 'rm -rf "$OUT"' EXIT
rsync -a site/ "$OUT/"
HELD=()
while IFS= read -r -d '' f; do
  [ -n "${SUPPORT_EMAIL:-}" ] && /usr/bin/sed -i '' "s|SUPPORT_EMAIL|${SUPPORT_EMAIL}|g" "$f"
  [ -n "${DATE_EFFECTIVE:-}" ] && /usr/bin/sed -i '' "s|DATE_EFFECTIVE|${DATE_EFFECTIVE}|g" "$f"
  if grep -qE 'SUPPORT_EMAIL|DEVELOPER_NAME|DATE_EFFECTIVE' "$f"; then HELD+=("${f#$OUT/}"); rm "$f"; fi
done < <(find "$OUT" -type f \( -name '*.html' -o -name '*.txt' -o -name '*.json' \) -print0)
# --delete removes stale files, but never a held page that is already live with real values.
EXCLUDES=(); for h in "${HELD[@]+"${HELD[@]}"}"; do EXCLUDES+=(--exclude "/$h"); done
find "$OUT" -type d -exec chmod 755 {} +; find "$OUT" -type f -exec chmod 644 {} +
rsync -a --delete "${EXCLUDES[@]+"${EXCLUDES[@]}"}" "$OUT/" "$HOST:$DEST/"
BAD=0
while IFS= read -r -d '' f; do
  rel="${f#$OUT/}"
  # Cloudflare strips its <!--email_off--> markers, so compare against the file without them.
  if curl -fsS --max-time 15 "$URL/$rel?v=$(date +%s)" | cmp -s - <(/usr/bin/sed -e 's|<!--/*email_off-->||g' "$f"); then :; else echo "MISMATCH $rel"; BAD=1; fi
done < <(find "$OUT" -type f -print0)
for h in "${HELD[@]+"${HELD[@]}"}"; do echo "HELD $h (placeholder left: fill tools/site.env)"; done
[ "$BAD" = 0 ] || exit 7
echo "PUBLISHED $URL/"
