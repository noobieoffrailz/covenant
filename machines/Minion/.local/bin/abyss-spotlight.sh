#!/bin/bash
# Adds the Abyss theme's Spotlight banner to Jellyfin's web page.
# Install: bash ~/.local/bin/abyss-spotlight.sh
# Remove:  bash ~/.local/bin/abyss-spotlight.sh --remove
# The files are inside Jellyfin.app, so install again after Jellyfin updates.
set -euo pipefail

# Locked to a version that has been read. Read the changes before changing this:
# the code uses Jellyfin's login token in the browser.
COMMIT="bd6362a08a4a67c07cee1c2de91764549fc12d28"
BASE="https://raw.githubusercontent.com/AumGupta/abyss-jellyfin/$COMMIT/scripts/spotlight"
WEB="${JELLYFIN_WEB:-/Applications/Jellyfin.app/Contents/Resources/jellyfin-web}"
TAG='<script src="ui/spotlight-loader.js" data-abyss-spotlight></script>'
FILES=(spotlight.html spotlight.css spotlight-loader.js)
INDEX="$WEB/index.html"

if [ ! -f "$INDEX" ]; then
  echo "Jellyfin's web folder not found: $WEB" >&2
  exit 1
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# index.html without an earlier Spotlight line
TAG="$TAG" perl -0pe 's/\Q$ENV{TAG}\E//g' "$INDEX" > "$TMP/clean.html"

if [ "${1:-}" = "--remove" ]; then
  cat "$TMP/clean.html" > "$INDEX"
  for f in "${FILES[@]}"; do rm -f "$WEB/ui/$f"; done
  rmdir "$WEB/ui" 2>/dev/null || true
  echo "Spotlight removed. Reload the page in the browser."
  exit 0
fi

if ! grep -qi '</body>' "$TMP/clean.html"; then
  echo "index.html doesn't look as expected, nothing was changed." >&2
  exit 1
fi

# Download everything first, only then change Jellyfin
for f in "${FILES[@]}"; do curl -fsSL "$BASE/$f" -o "$TMP/$f"; done
TAG="$TAG" perl -0pe 's/(<\/body>)/$ENV{TAG}$1/i' "$TMP/clean.html" > "$TMP/new.html"

mkdir -p "$WEB/ui"
for f in "${FILES[@]}"; do cat "$TMP/$f" > "$WEB/ui/$f"; done
cat "$TMP/new.html" > "$INDEX"
echo "Spotlight installed. Reload the page in the browser."
