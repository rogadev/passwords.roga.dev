#!/usr/bin/env bash
# Fails when production isn't serving the latest commit on main. Vercel records each deploy as a
# GitHub deployment, so a commit on main with no successful Production deployment means Vercel
# stopped deploying: for example, its link to this repository broke, or the build failed.
set -euo pipefail

# Vercel usually finishes within minutes; give a fresh commit time before calling it stuck.
grace_seconds=$((3 * 3600))

read -r sha committed_at < <(gh api "repos/$GITHUB_REPOSITORY/commits/main" \
  --jq '"\(.sha) \(.commit.committer.date)"')
age=$(( $(date +%s) - $(date -d "$committed_at" +%s) ))

if [ "$age" -lt "$grace_seconds" ]; then
  echo "main is at ${sha:0:7}, committed $((age / 60)) minutes ago; too recent to judge the deploy."
  exit 0
fi

deployment_id="$(gh api "repos/$GITHUB_REPOSITORY/deployments?environment=Production&sha=$sha&per_page=1" \
  --jq '.[0].id // empty')"

if [ -z "$deployment_id" ]; then
  echo "::error::Vercel has not deployed main (${sha:0:7}) to production. Check the project's Git connection in Vercel (Settings, Git)."
  exit 1
fi

state="$(gh api "repos/$GITHUB_REPOSITORY/deployments/$deployment_id/statuses?per_page=1" \
  --jq '.[0].state // "none"')"

if [ "$state" != "success" ]; then
  echo "::error::The production deploy of main (${sha:0:7}) is '$state', not 'success'. Check the deployment's build log in Vercel."
  exit 1
fi

echo "Production is serving main (${sha:0:7})."
