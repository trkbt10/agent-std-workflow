#!/usr/bin/env bash
# Dispatch one atomic task to Codex (GPT-5.6) as the executor.
# The main context (Fable) is the planner/verifier; this script is the
# hand-off boundary of the orchestrate-codex skill.
#
# Usage:
#   codex-run.sh <task-file> [work-dir]
#
# The task file is the full prompt Codex receives (goal + files-in-scope +
# acceptance criteria, plus any appended verify-failure output on a retry).
#
# Env overrides:
#   CODEX_MODEL   (default: gpt-5.6-luna)  luna=default workhorse (max effort),
#                                          sol=pinned logic-dense kernels only,
#                                          terra=do not choose
#   CODEX_EFFORT  (default: max)           none|low|medium|high|xhigh|max
#                                          (GPT-5.6 tiers reject 'minimal')
#   CODEX_SANDBOX (default: workspace-write)
#   CODEX_HOME    (respected by codex for auth/config)
#
# GPT-5.6 model ids need codex-cli >= 0.144.

set -euo pipefail

TASK_FILE="${1:?usage: codex-run.sh <task-file> [work-dir]}"
WORK_DIR="${2:-$PWD}"
MODEL="${CODEX_MODEL:-gpt-5.6-luna}"
EFFORT="${CODEX_EFFORT:-max}"
SANDBOX="${CODEX_SANDBOX:-workspace-write}"

[ -f "$TASK_FILE" ] || { echo "task file not found: $TASK_FILE" >&2; exit 2; }

OUT_DIR="$WORK_DIR/.codex/out"
mkdir -p "$OUT_DIR"
TS="$(date +%Y%m%d-%H%M%S)"
LAST="$OUT_DIR/${TS}.last.md"
LOG="$OUT_DIR/${TS}.jsonl"

echo ">> codex exec  model=$MODEL effort=$EFFORT sandbox=$SANDBOX  task=$TASK_FILE" >&2

# Non-interactive: in workspace-write, codex auto-executes model commands
# inside the sandbox with no approval prompts. Final message -> $LAST,
# full event stream -> $LOG (for auditing the trajectory).
# stdin MUST be closed (< /dev/null): codex exec reads a non-TTY stdin as
# additional prompt input and deadlocks if the pipe never delivers EOF.
codex exec < /dev/null \
  -C "$WORK_DIR" \
  --skip-git-repo-check \
  -m "$MODEL" \
  -c model_reasoning_effort="$EFFORT" \
  --sandbox "$SANDBOX" \
  --json \
  --output-last-message "$LAST" \
  "$(cat "$TASK_FILE")" \
  | tee "$LOG" >&2

echo "" >&2
echo "LAST_MESSAGE_FILE=$LAST"
echo "EVENT_LOG=$LOG"
