#!/usr/bin/env bash
# Brings the git-ignored files a build needs into a new worktree (T3 runs this on worktree create, see t3.json).
# Safe to run by hand and to run again: it never overwrites anything already there.
# `--links` is what the install scripts run when .env is missing, because T3 does not always run this script
# for a worktree an agent creates.
set -euo pipefail

here=$(git rev-parse --show-toplevel)
# The first entry of `git worktree list` is always the main checkout, wherever this worktree lives.
main=$(git worktree list --porcelain | awk '/^worktree /{print substr($0, 10); exit}')
[ "$here" != "$main" ] || { echo "This is the main checkout: nothing to bring."; exit 0; }

# Secrets and local settings: symlinked, so editing them in the main checkout reaches every worktree.
# Config/Local.xcconfig holds the team id and bundle id, so a worktree build is signed like the main checkout's.
link=(
  .env
  .env.beta
  Config/Local.xcconfig
)

for f in "${link[@]}"; do
  if [ -e "$main/$f" ] && [ ! -e "$here/$f" ]; then
    mkdir -p "$here/$(dirname "$f")"
    ln -s "$main/$f" "$here/$f"
    echo "linked $f"
  fi
done
