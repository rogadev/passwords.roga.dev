#!/usr/bin/env bash
# Fails unless the built service worker precaches the page, its JS and CSS bundles, and its
# fonts. A dependency change once left dist/sw.js precaching only the icons, so the app would
# not load offline while the build and every test still passed.
set -euo pipefail

sw="${1:-dist/sw.js}"

for pattern in 'url:"index\.html"' 'url:"assets/[^"]+\.js"' 'url:"assets/[^"]+\.css"' 'url:"fonts/[^"]+\.woff2"'; do
  if ! grep -Eq "$pattern" "$sw"; then
    echo "::error file=$sw::Service worker does not precache $pattern, so the app would not load offline."
    exit 1
  fi
done

echo "Unique precached URLs: $(grep -Eo 'url:"[^"]+"' "$sw" | sort -u | wc -l)"
