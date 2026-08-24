---
name: orchestrate-mixed
description: Mixed variant of orchestrate. Route each task by shape to either Claude subagents (Opus / Sonnet via Agent / Workflow) or Codex executors (GPT-5.6 luna at max effort / sol via the codex CLI), spending two separate budgets; the orchestrator still owns plan, verification, integration, and the single per-request full gate. Trigger on "mixed mode", "use both claude and codex", 「ミックスモード」「claudeとcodex両方で」「複合で進めて」.
---

# Orchestrate — Mixed mode

A variant of `orchestrate` that commands **two executor pools at once**. It is
*mixed*, not hybrid: the executor pools are mixed per task, while the
orchestration method itself stays one and unchanged. The two pools:

- **Claude pool** — subagents via the Agent / Workflow tools (Opus / Sonnet),
  operated exactly as the `orchestrate` skill defines (delegation brief, model
  × effort by difficulty).
- **Codex pool** — `codex exec` executors (GPT-5.6 luna-max / sol), operated
  exactly as the `orchestrate-codex` skill defines (atomic task file with an
  objective verify command, dispatched through that skill's
  `scripts/codex-run.sh`).

The orchestration discipline is unchanged: you decompose, write the briefs,
verify, integrate, run red→green and the full gate **once per request**, and
write the final report in your own words. What this variant adds is the
**routing decision** per task.

## Routing by task shape

| Task shape | Route to | Why |
| --- | --- | --- |
| Exploration, investigation, cross-file understanding, doc/report drafting | **Claude Sonnet** (parallel agents) | needs repo-wide context, conversation context, and MCP/search tools |
| Design judgment, ambiguous debugging, adversarial-verification judging | **Claude Opus** (medium effort + an explicit deliberation instruction — Opus 5 overthinks at high, per `orchestrate`'s quirk note) | judgment-heavy; the Claude side is also the verifier of record |
| Well-specified diff production with an objective gate; bulk mechanical edits / codemods | **Codex luna (`max`)** | cheapest strong executor; thrives when the spec is pinned |
| One logic-dense kernel (algorithm, invariant, parser) with a tightly pinned, minimal-scope spec | **Codex sol** | extremely strong at grinding specific logic; narrow view + overengineering risk, so pin the spec and forbid extras |
| Decomposition, briefs, cross-checking, integration, final gate, final report | **Orchestrator itself** | never delegated |

Codex terra is not part of the routing (luna-max beats it for the price); use
it only when the user explicitly names it.

## Routing rules

- **No gate → no Codex.** A task without a shell-checkable verify command
  either goes to the Claude pool or gets its gate written first. Codex output
  is accepted only through the objective gate + your diff read.
- **Verification never crosses to Codex.** Codex executes; the Claude side
  (you, or an Opus judge you brief) verifies. Never let an executor
  self-certify.
- **Two budgets, spend deliberately.** Claude agents burn the Claude budget;
  Codex burns the ChatGPT-plan budget. Prefer luna-max for token-heavy diff
  production to preserve the Claude budget; prefer Claude where the task needs
  session context or tools Codex cannot reach.
- **Parallelism:** Claude read-tasks parallelize freely; write-tasks isolate
  per the workspace's worktree discipline. Codex tasks parallelize within a
  wave only with disjoint file scopes. When both pools write concurrently,
  give them disjoint scopes or separate worktrees — you are the integrator.
- **Escalation is a routing change, not a bigger hammer.** luna-max failing
  twice → first suspect a spec gap and sharpen the task file; then sol if the
  failure is logic-dense, or an Opus agent if it is design-dense. Conflicting
  answers between pools → you judge, against the source.

## The working pattern

1. Decompose the request into a "task × shape × pool × model" table (in your
   head or in `.codex/TASKS.md` when the Codex share is non-trivial).
2. Prove red once at the start of the request (either pool may do it).
3. Launch the independent work of both pools in parallel; brief each per its
   own skill's format.
4. Cross-check results yourself between stages; intermediate stages get local
   checks only.
5. Integrate, run the full gate once (or leave it to the landing path's
   mechanical gate), and write the final report yourself.
