#!/usr/bin/env bash
# List the worktrees registered on source/ (the canonical repo).
#
# Usage: scripts/wt-list.sh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
git -C "$ROOT_DIR/source" worktree list
