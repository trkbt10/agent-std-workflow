#!/usr/bin/env bash
# Cut a new feature worktree from source/.
#
# Usage: scripts/wt-new.sh <feature-branch-name> [base-ref]
#
# Creates worktrees/<feature-branch-name> as an isolated working tree on a new
# branch cut from source's <base-ref> (default: main). If the branch already
# exists, it is checked out into the new worktree instead of being recreated.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT_DIR/source"
WT_DIR="$ROOT_DIR/worktrees"

BRANCH="${1:-}"
BASE="${2:-main}"

if [[ -z "$BRANCH" ]]; then
  echo "usage: $(basename "$0") <feature-branch-name> [base-ref]" >&2
  exit 2
fi
# `.git` is a directory for a plain repo but a file for a submodule worktree,
# so probe with git rather than testing for a directory.
if ! git -C "$SRC" rev-parse --git-dir >/dev/null 2>&1; then
  echo "error: $SRC is not a git repository" >&2
  exit 1
fi
if ! git -C "$SRC" rev-parse --verify -q "$BASE^{commit}" >/dev/null; then
  echo "error: base ref '$BASE' has no commit in source/ — make the initial commit first" >&2
  exit 1
fi

TARGET="$WT_DIR/$BRANCH"
if [[ -e "$TARGET" ]]; then
  echo "error: $TARGET already exists" >&2
  exit 1
fi
mkdir -p "$(dirname "$TARGET")"

if git -C "$SRC" show-ref --verify -q "refs/heads/$BRANCH"; then
  echo "branch '$BRANCH' already exists — checking it out into a new worktree"
  git -C "$SRC" worktree add "$TARGET" "$BRANCH"
else
  git -C "$SRC" worktree add "$TARGET" -b "$BRANCH" "$BASE"
fi

REL="worktrees/$BRANCH"
echo
echo "✓ worktree ready: $REL  (branch '$BRANCH', based on '$BASE')"
echo "  work:  cd $REL  &&  …  &&  git add -A && git commit"
echo "  land:  scripts/wt-land.sh $BRANCH"
