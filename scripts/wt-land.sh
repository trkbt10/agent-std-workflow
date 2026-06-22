#!/usr/bin/env bash
# Land a feature worktree's commits onto source/ main via cherry-pick.
#
# Usage: scripts/wt-land.sh <feature-branch-name> [onto-ref]
#
# Cherry-picks every commit in `<onto-ref>..<feature-branch-name>` onto
# <onto-ref> (default: main) in source/. The feature branch is left intact;
# remove it with wt-remove.sh once you are satisfied with the result.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT_DIR/source"

BRANCH="${1:-}"
ONTO="${2:-main}"

if [[ -z "$BRANCH" ]]; then
  echo "usage: $(basename "$0") <feature-branch-name> [onto-ref]" >&2
  exit 2
fi
if ! git -C "$SRC" show-ref --verify -q "refs/heads/$BRANCH"; then
  echo "error: branch '$BRANCH' not found in source/" >&2
  exit 1
fi
if ! git -C "$SRC" rev-parse --verify -q "refs/heads/$ONTO" >/dev/null; then
  echo "error: onto branch '$ONTO' not found in source/" >&2
  exit 1
fi

COUNT="$(git -C "$SRC" rev-list --count "$ONTO..$BRANCH")"
if [[ "$COUNT" -eq 0 ]]; then
  echo "nothing to land: '$BRANCH' has no commits beyond '$ONTO'"
  exit 0
fi

echo "landing $COUNT commit(s) from '$BRANCH' onto '$ONTO':"
git -C "$SRC" log --oneline --reverse "$ONTO..$BRANCH"
echo

# Move source's main working tree onto the target branch, then replay the
# feature commits. cherry-pick A..B == commits reachable from B but not A.
git -C "$SRC" switch "$ONTO"
if ! git -C "$SRC" cherry-pick "$ONTO..$BRANCH"; then
  echo >&2
  echo "✗ cherry-pick stopped (conflicts). Resolve them in source/, then run:" >&2
  echo "    git -C source cherry-pick --continue" >&2
  echo "  or abort with:" >&2
  echo "    git -C source cherry-pick --abort" >&2
  exit 1
fi

echo
echo "✓ landed '$BRANCH' onto '$ONTO'."
echo "  clean up: scripts/wt-remove.sh $BRANCH --delete-branch"
