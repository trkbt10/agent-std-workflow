---
name: orchestrate-codex
description: Codex-executor variant of orchestrate. The main context (Fable) plans and verifies; Codex (GPT-5.6 via the codex CLI) executes every file edit under an objective per-task gate — luna at max effort by default, sol only for pinned logic-dense kernels, terra not used. Trigger on "codex mode", "have codex build it", "delegate implementation to codex", 「codexで実行」「codexモード」「codexに実装させて」.
---

# Orchestrate — Codex mode

A variant of `orchestrate`: the orchestration discipline is identical (you
direct, verify, and integrate; red→green and the full gate run **once per
request**; the final report is written in your own words), but the **executor
of every file edit is Codex**, not a Claude subagent. The hand-off boundary is
this skill's `scripts/codex-run.sh`. During EXECUTE you do not edit product
code yourself — wanting to fix something is a VERIFY retry, not a silent edit.

## Model routing (GPT-5.6 tiers) — Luna-max first

Assign the tier per task at plan time:

- **luna** (`gpt-5.6-luna`) at **`max` effort — the DEFAULT for everything**,
  including complex multi-file tasks and the plan-critique pass. It is the
  cheapest tier, and at max effort it is both powerful and cheap — the
  price/strength winner. What makes it reliable on hard tasks is the pinned
  spec (target file tree, frozen API, acceptance criteria, behavioral traps
  enumerated), so write specs to that bar instead of reaching for a bigger
  model.
- **sol** (`gpt-5.6-sol`) — the SPECIALIST, not an upgrade path for everything:
  use it to nail one well-pinned, logic-dense kernel (an algorithm, a tricky
  invariant, a parser — competitive-programmer-grade work), where its ability
  to grind a specific piece of logic is extremely high. Known weaknesses: a
  narrow field of view and a tendency to overengineer. Guardrails: dispatch it
  only with a tightly pinned spec, a minimal file scope (ideally one module),
  and acceptance criteria that forbid extras ("no public API beyond X", "no
  new dependencies"). Sol is also the final-retry escalation for a logic-dense
  task that failed twice on luna-max.
- **terra** (`gpt-5.6-terra`) — **do not choose.** It is the middle tier, but
  luna at max effort is stronger for the price. Use only when the user
  explicitly names it.

Effort values the GPT-5.6 tiers accept: `none | low | medium | high | xhigh |
max` (`minimal` is rejected by these models with a 400). Effort demonstrably
changes behavior, not just cost — luna at low effort pattern-matches where
luna at max reasons — so never quietly lower it. GPT-5.6 model ids need
codex-cli **>= 0.144**.

## Step 0 — Pick the path

- **Light path** — a single, tightly-scoped change (one file, obvious): skip
  the artifacts. Write the task straight to `.codex/task.md`, run EXECUTE once,
  then VERIFY. Don't build SPEC/TASKS for a one-liner.
- **Full path** — anything multi-step, multi-file, or with
  ordering/dependencies: PLAN → EXECUTE → VERIFY in waves below.

## PLAN (you, read-only)

1. Explore read-only (delegating exploration to Claude subagents per
   `orchestrate` is fine). Do not edit yet.
2. Write to the working dir:
   - `.codex/SPEC.md` — overall goal, constraints, non-goals.
   - `.codex/TASKS.md` — atomic tasks, each:
     ```
     ## T1: <short goal>
     Depends on: <task ids, or "none">
     Files in scope: <paths>
     Model: <luna (default) | sol — per Model routing above>
     Change: <precise description>
     Target file tree: <MANDATORY for any task that creates source files —
       the exact folders/files it will produce>
     Acceptance criteria: <observable conditions that mean done>
     Verify command: <shell command, exits 0 iff the task succeeded>
     ```
   **Layout-first spec gate (hard rule):** a task that creates source files
   without an explicit target file tree is NOT ready to dispatch. Validate the
   tree against the project's structure rules first; the verify command must
   assert the tree mechanically. Structure feedback from the user is a spec
   bug — fix the template, not just the code.
   - `.codex/state.json` — machine-readable status so the run is resumable:
     `{"tasks": {"T1": {"status": "pending", "wave": 1, "modified": [], "log": ""}}}`.
     Statuses: `pending → running → passed | failed`.
3. Derive **waves** from `Depends on`: tasks whose dependencies are all
   `passed` form the next wave. Prefer many small tasks over one large one.
4. **Plan review pass:** dispatch the plan to Codex read-only (luna-max) to
   critique it before any code is written —
   `CODEX_SANDBOX=read-only bash <skill>/scripts/codex-run.sh <plan-critique-prompt-file> "$PWD"`
   — asking for missing tasks, wrong scoping, and gates too weak to catch
   failure. Fold the feedback in.
5. Show SPEC.md + TASKS.md to the user before executing unless told to run
   straight through.

## EXECUTE (Codex, per task — parallel within a wave)

1. Write the task's prompt to `.codex/task-<id>.md` — copy Change,
   Files-in-scope, and Acceptance criteria verbatim, and append:
   > Make ONLY the changes for this task. Do not touch files outside the
   > listed scope. Do NOT commit or push. When done, summarize the diff you
   > made.
2. Set `state.json` task → `running`, then dispatch:
   ```bash
   bash .claude/skills/orchestrate-codex/scripts/codex-run.sh .codex/task-<id>.md <work-dir>
   ```
   Defaults: `gpt-5.6-luna`, `model_reasoning_effort=max`, `workspace-write`.
   For a task marked `Model: sol`, prefix with `CODEX_MODEL=gpt-5.6-sol`
   (default effort for sol: `high`; raise via `CODEX_EFFORT` only for the very
   hardest kernels). The script prints `LAST_MESSAGE_FILE=` and `EVENT_LOG=`.
3. Tasks in the **same wave** may run in parallel *only* when their file
   scopes are disjoint — otherwise their diffs collide. Codex never pushes;
   local edits only, so you stay the integrator.
4. **Never edit product code yourself here.**

> **Hard rule:** the executor has no stdin — any approval prompt deadlocks it.
> `workspace-write` auto-runs commands in-sandbox without prompting; keep it
> that way. Never route the executor into an interactive/approval-required
> mode.

## VERIFY (you — between every wave, before the next launches)

1. Run the task's **Verify command** — the objective gate comes first.
2. **If it fails** → auto-retry (cap **3 per task**): append the failing
   output to `.codex/task-<id>.md` under `## Verify failure (attempt N)` with
   a one-line hint, re-dispatch on luna-max. **Tier escalation:** only the
   FINAL retry of a *logic-dense* task may go to sol — and before escalating,
   ask whether the SPEC was underspecified: repeated failures usually mean a
   spec gap, and sharpening the task file is cheaper and more durable than a
   bigger model. After 3, set `failed`, **stop and escalate** to the user with
   diff + failures + root-cause read. Never silently take over.
3. **If it passes** → read `git diff` against the acceptance criteria: meets
   criteria? in scope? no regressions, no overengineered extras (watch for
   this especially on sol output)? A wrong diff behind a green gate = failure;
   re-dispatch and tighten the gate.
4. On pass, set `state.json` → `passed` with modified files + log path. **Do
   not launch the next wave until every task in the current wave is
   `passed`.**

## Finish

All tasks `passed` → run the request-wide full gate **once** (per
`orchestrate`'s red→green-per-request rule; the concrete gate commands are the
workspace CLAUDE.md's), then summarize: tasks completed, net diff, anything
flagged. `.codex/out/*.jsonl` + `state.json` are the audit trail.

## Notes

- Prerequisites: `codex` on PATH and authed (`codex login status`), codex-cli
  >= 0.144 for the GPT-5.6 ids.
- Git stays yours: Codex never commits; you commit only after VERIFY passes,
  following the workspace's isolation discipline (worktree → cherry-pick where
  the workspace defines it). Keep `.codex/` out of every commit.
- To resume an interrupted run, read `state.json` and continue from the first
  non-`passed` task.
