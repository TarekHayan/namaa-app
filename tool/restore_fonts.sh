#!/usr/bin/env bash
# Puts the Thmanyah font files in place on CI. Their license forbids sharing
# the files, so they are kept in the repository's secrets and not in Git:
# FONT_1 to FONT_5 joined are a base64 .tar.xz of the three .otf files.
set -euo pipefail

to=assets/fonts/thmanyahsans
if [ -f "$to/thmanyahsans-Regular.otf" ]; then
  echo "The fonts are already here."
  exit 0
fi
if [ -z "${FONT_1:-}" ]; then
  echo "The font secrets are missing. See README.md, Fonts." >&2
  exit 1
fi
mkdir -p "$to"
printf %s "$FONT_1$FONT_2$FONT_3$FONT_4$FONT_5" | openssl base64 -d -A | tar -xJf - -C "$to"
ls "$to"
