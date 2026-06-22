#!/usr/bin/env bash
# Bootstrap a disposable, deterministic verification sandbox.
#
# The orchestrator owns the ENTRY POINT and the CONTRACT; the product owns the
# IMPLEMENTATION. This script delegates to a `fixture` target that source/
# defines, passing the sandbox directory via the DIR variable. source/ maps that
# target onto its own toolchain.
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

# source/ is "populated" once the submodule has any content checked out.
if [[ ! -d "$ROOT/source" || -z "$(ls -A "$ROOT/source" 2>/dev/null)" ]]; then
  cat >&2 <<EOF
source/ is not populated yet. Add the product first:

  git submodule add <product-repo-url> source
  make install

Then define a deterministic 'fixture' target in source/ (see the contract at the
top of scripts/fixture.sh) and re-run 'make fixture'.
EOF
  exit 2
fi

# The product owns the fixture implementation; the orchestrator only delegates.
# Contract: source/ exposes a `fixture` make target that rebuilds the sandbox at
# the directory passed as DIR. source/'s Makefile maps it onto its toolchain.
MAKE_BIN="${MAKE:-make}"

if "$MAKE_BIN" -C "$ROOT/source" -n fixture >/dev/null 2>&1; then
  echo "Bootstrapping fixture at $FIXTURE (delegating to source/ 'fixture' target)…"
  exec "$MAKE_BIN" -C "$ROOT/source" fixture DIR="$FIXTURE"
fi

cat >&2 <<EOF
No 'fixture' target found in source/.

Define one so the product owns what its sandbox is: a 'fixture' target in
source/Makefile (or whatever source/ uses) that reads the sandbox directory from
the DIR variable, rebuilds it from scratch, and seeds every state the
verify-before-land skill needs — including the empty/zero and error states, not
only the happy path. Then re-run 'make fixture'.
EOF
exit 2
