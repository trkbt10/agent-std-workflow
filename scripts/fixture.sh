#!/usr/bin/env bash
# Bootstrap a disposable, deterministic verification sandbox.
#
# The orchestrator owns the ENTRY POINT and the CONTRACT; the product owns the
# IMPLEMENTATION. This script delegates to a `fixture` script defined at the root
# of source/ (the Bun monorepo), passing the sandbox directory as the first arg.
#
# A fixture must be:
#   - deterministic  — the same data every run (no clocks, no random ids);
#   - disposable     — rebuilt from scratch, never hand-edited;
#   - complete       — it must populate the exact states the verification needs,
#                      including the empty/zero state and the error/busy state,
#                      not only the happy path.
#
# Used by the `verify-before-land` skill (Layer 2: visual capture) so the running
# product has real, known data to inspect.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FIXTURE="${1:-/tmp/std-workspace-fixture}"

if [[ ! -f "$ROOT/source/package.json" ]]; then
  cat >&2 <<EOF
source/ is not populated yet. Add the product first:

  git submodule add <product-repo-url> source
  make install

Then define a deterministic 'fixture' script at the root of source/ (see the
contract at the top of scripts/fixture.sh) and re-run 'make fixture'.
EOF
  exit 2
fi

has_fixture="$(cd "$ROOT/source" && bun -e 'const p=require("./package.json");process.stdout.write(p.scripts&&p.scripts.fixture?"1":"")' 2>/dev/null || true)"

if [[ "$has_fixture" == "1" ]]; then
  echo "Bootstrapping fixture at $FIXTURE (delegating to source/ 'fixture' script)…"
  exec bun run --cwd "$ROOT/source" fixture "$FIXTURE"
fi

cat >&2 <<EOF
No 'fixture' script found in source/package.json.

Define one so the product owns what its sandbox is. It should accept the sandbox
directory as \$1, rebuild it from scratch, and seed every state the
verify-before-land skill needs. For this product (web + api + core) that usually
means: a seeded database, a known set of dashboard rows, and an explicit empty
state and error state.

  // source/package.json
  "scripts": { "fixture": "bun run scripts/seed-fixture.ts" }

Then re-run 'make fixture'.
EOF
exit 2
