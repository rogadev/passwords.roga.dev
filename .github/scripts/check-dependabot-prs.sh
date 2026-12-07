#!/usr/bin/env bash
# Fails when a Dependabot PR has been open for more than 3 days. Patch and minor updates
# normally merge on their own within hours, so a PR still open after 3 days is either a major
# update waiting for review or an update whose checks failed.
set -euo pipefail

stuck="$(gh pr list --repo "$GITHUB_REPOSITORY" --author app/dependabot --state open \
  --json number,title,url,createdAt \
  --jq '.[] | select((now - (.createdAt | fromdateiso8601)) > 259200) | "#\(.number) \(.title) \(.url)"')"

if [ -n "$stuck" ]; then
  echo "::error::Dependabot PRs open for more than 3 days need a person: a major update to review, or failed checks to fix."
  echo "$stuck"
  exit 1
fi

echo "No Dependabot PRs waiting."
