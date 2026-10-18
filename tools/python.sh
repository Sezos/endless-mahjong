#!/bin/bash
# Runs a release tool with a Python that has the 'cryptography' package and a working XML parser
# (Homebrew Python may lack both; macOS's /usr/bin/python3 has them). Override with EM_PYTHON.
for candidate in "${EM_PYTHON:-}" python3 /usr/bin/python3; do
  [ -n "$candidate" ] && command -v "$candidate" >/dev/null 2>&1 || continue
  "$candidate" -c "import cryptography, xml.etree.ElementTree as E; E.fromstring('<a/>')" >/dev/null 2>&1 && exec "$candidate" "$@"
done
echo "no Python with the 'cryptography' package found; set EM_PYTHON" >&2
exit 9
