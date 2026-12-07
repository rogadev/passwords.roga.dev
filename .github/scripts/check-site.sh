#!/usr/bin/env bash
# Fails unless the production site serves the page, the JS and CSS it links to, and the files
# that make it installable and usable offline.
set -euo pipefail

base="${1:-https://passwords.roga.dev}"

fetch() {
  curl -fsSL --retry 3 --retry-all-errors --max-time 30 "$1"
}

html="$(fetch "$base/")" || { echo "::error::$base/ did not load."; exit 1; }

if ! grep -q '<title>Password Generator' <<<"$html"; then
  echo "::error::$base/ loaded, but it is not the password generator page."
  exit 1
fi

assets="$(grep -Eo '/assets/[^"]+\.(js|css)' <<<"$html" | sort -u)"
if [ -z "$assets" ]; then
  echo "::error::$base/ links to no JS or CSS bundles."
  exit 1
fi

for path in $assets /sw.js /registerSW.js /manifest.webmanifest; do
  if ! fetch "$base$path" > /dev/null; then
    echo "::error::$base$path did not load."
    exit 1
  fi
  echo "OK $path"
done
