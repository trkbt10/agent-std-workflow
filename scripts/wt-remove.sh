#!/usr/bin/env bash
# Remove a feature worktree, optionally deleting its branch.
#
# Usage: scripts/wt-remove.sh <feature-branch-name> [--delete-branch] [--force]
#
#   --delete-branch   also delete the branch (use after a successful land)
#   --force           remove even if the worktree has uncommitted changes
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT_DIR/source"
WT_DIR="$ROOT_DIR/worktrees"

BRANCH="${1:-}"
if [[ -z "$BRANCH" ]]; then
  echo "usage: $(basename "$0") <feature-branch-name> [--delete-branch] [--force]" >&2
  exit 2
fi
shift

DELETE_BRANCH=false
FORCE=false
for arg in "$@"; do
  case "$arg" in
    --delete-branch) DELETE_BRANCH=true ;;
    --force) FORCE=true ;;
    *) echo "error: unknown option '$arg'" >&2; exit 2 ;;
  esac
done

TARGET="$WT_DIR/$BRANCH"
if $FORCE; then
  git -C "$SRC" worktree remove --force "$TARGET"
else
  git -C "$SRC" worktree remove "$TARGET"
fi
git -C "$SRC" worktree prune
echo "✓ removed worktree worktrees/$BRANCH"

# Tidy empty parent directories left by a nested branch name (e.g. feat/x
# created worktrees/feat/). Stop at worktrees/ and at the first non-empty dir.
parent="$(dirname "$TARGET")"
while [[ "$parent" == "$WT_DIR"/* ]]; do
  rmdir "$parent" 2>/dev/null || break
  parent="$(dirname "$parent")"
done

if $DELETE_BRANCH; then
  git -C "$SRC" branch -D "$BRANCH"
  echo "✓ deleted branch '$BRANCH'"
fi
