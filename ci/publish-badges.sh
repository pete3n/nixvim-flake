#!/usr/bin/env bash
# Publish one layer's per-system status badges to the `badges` branch as
# shields.io endpoint JSON (e.g. checks-x86_64-linux.json).
#
# Usage: publish-badges.sh <layer> <status-dir>
#   <status-dir> holds one <system>.status file per system, each containing a
#   GitHub job result (success, failure, cancelled, skipped). A missing file
#   is shown as "skipped".
#
# Two workflows (checks and functional) publish to the same branch, so this
# updates only its own layer's files on top of whatever is there, and retries
# if the other workflow pushed in between. Needs GH_TOKEN and REPO.
set -euo pipefail

layer="$1"
# Absolute, because the script changes into a clone of the badges branch.
# The directory may not exist if no job uploaded a status.
status_dir="$(cd "$2" 2>/dev/null && pwd || echo /nonexistent)"
systems=(x86_64-linux aarch64-linux aarch64-darwin)
remote="https://x-access-token:${GH_TOKEN}@github.com/${REPO}.git"

write_badge() {
  local file="$1" label="$2" result="$3" message color
  case "$result" in
    success)    message=passing;   color=brightgreen ;;
    failure)    message=failing;   color=red ;;
    cancelled)  message=cancelled; color=yellow ;;
    skipped|"") message=skipped;   color=lightgrey ;;
    *)          message="$result"; color=lightgrey ;;
  esac
  printf '{"schemaVersion":1,"label":"%s","message":"%s","color":"%s"}\n' \
    "$label" "$message" "$color" >"$file"
}

for attempt in 1 2 3 4 5; do
  work="$(mktemp -d)"
  # Start from the current branch if it exists, otherwise a fresh orphan.
  if git clone -q --depth 1 --branch badges "$remote" "$work" 2>/dev/null; then
    cd "$work"
  else
    cd "$work"
    git init -q -b badges
    git remote add origin "$remote"
  fi
  git config user.name "github-actions[bot]"
  git config user.email "41898282+github-actions[bot]@users.noreply.github.com"

  for system in "${systems[@]}"; do
    write_badge "$layer-$system.json" "$system" \
      "$(cat "$status_dir/$system.status" 2>/dev/null || echo skipped)"
  done

  git add .
  if git diff --cached --quiet; then
    echo "badges unchanged"
    exit 0
  fi
  git commit -q -m "ci: update $layer status badges [skip ci]"
  if git push -q origin badges; then
    exit 0
  fi
  echo "push raced with another workflow (attempt $attempt); retrying" >&2
  cd /
  rm -rf "$work"
  sleep $((attempt * 3))
done

echo "could not publish badges after 5 attempts" >&2
exit 1
