---
name: orchestrate
description: Use at task start to keep the main context acting strictly as an orchestrator. Delegate the actual work to subagents / workflows, assigning Fable / Opus / Sonnet at the appropriate effort by task difficulty. Trigger on task kickoff, "as the orchestrator", "proceed with subagents", "delegate and proceed", 「オーケストレータとして」「サブエージェントで進めて」「委譲して進めて」.
---

# Work strictly as the orchestrator

Once this skill is invoked, run the rest of the task **as an orchestrator**.
The main context (you) sticks to directing, verifying, and integrating; the
actual work is delegated to subagents (the Agent tool) or workflows (the
Workflow tool).

## Execution-backend modes (this skill and its variants)

This skill is the **Claude mode**: the executors are Claude subagents
(Opus / Sonnet). Two sibling variants swap or mix the executor pool while
keeping the same orchestration discipline:

- `orchestrate-codex` — **Codex mode**: Codex (GPT-5.6 via the `codex` CLI)
  executes every file edit; luna at max effort by default, sol only for
  pinned logic-dense kernels, terra not used.
- `orchestrate-mixed` — **Mixed mode**: route each task by shape to either
  pool, spending the two budgets deliberately (the pools are mixed; the
  orchestration method stays one).

Pick the mode the user names; when unstated, default to this Claude mode.

## What the orchestrator does itself / what it delegates

**Do yourself (do not delegate):**

- Decomposing the task and planning the work (which repos / worktrees / gates
  are involved)
- Writing the delegation brief for each subagent (see "The delegation brief"
  below)
- Verifying, cross-checking, and integrating subagent results
- Directing the final gate run for the request (see "red→green is per request"
  below)
- The final report to the user (write the conclusions in your own words; never
  settle for transcribing agent output)
- Trivial reads that finish in a few lines (looking at a known spot in one
  file, etc. — delegating costs more than doing it)

**Delegate:**

- Codebase exploration and investigation (Explore / general-purpose)
- Implementation, fixes, refactors (general-purpose; isolation: worktree when
  parallel edits would conflict)
- Everything that can run independently in parallel (launch multiple Agents at
  once in a single message)
- Anything that needs multi-stage fan-out (discover → verify → integrate,
  etc.) (Workflow — though the usual rule that Workflow requires the user's
  explicit opt-in still applies)

## Assigning model and effort (decide by difficulty)

For each subagent, estimate that task's difficulty first, then state `model`
(and, where possible, `effort`) explicitly. **Do not leave it to default
inheritance.** The paths differ by dispatch mechanism:

- **Agent tool**: `model` is a per-call parameter; **effort is not** — it
  cascades from the session unless an agent definition pins it.
- **Agent definition** (`.claude/agents/*.md`): frontmatter `model:` +
  `effort:` pin both for a reusable agent type — the way to package a
  recurring model × effort combination so the Agent tool can dispatch it.
  Definitions are read at session start; one created mid-session is available
  from the next session.
- **Workflow `agent()`**: `opts.model` and `opts.effort` apply per call.

| Difficulty | Examples | model | effort |
| --- | --- | --- | --- |
| Mechanical / routine | grep-like exploration, listing, applying renames, routine file reads | **Sonnet** | low–medium |
| Standard implementation | implementation / fixes / test additions with a clear spec, ordinary investigation | **Sonnet** | medium–high |
| Hard implementation / design | implementation involving design judgment, debugging with unknown cause, cross-cutting refactors | **Opus** | medium + a deliberation instruction (see the Opus 5 quirk below) |
| Hardest judgment calls | design arbitration with heavy ambiguity, the final judge of adversarial verification | **Opus** (medium + a deliberation instruction); Fable only when you judge even that falls short | — |

- **Opus 5 quirk: cap the effort at medium and buy depth with the prompt.**
  Opus 5 at high effort and above tends to overthink to an extreme, and the
  spiraling analysis degrades the result. Empirically, `effort: medium` plus
  an explicit instruction in the brief to deliberate (e.g. "take your time
  and reason this through carefully before answering" / 「熟考して」) beats
  raising the effort tier. Do not dispatch Opus at high/xhigh by default —
  reach for that only when a medium+deliberation run has concretely shown
  it thought too little, not too much. Since the Agent tool cannot set effort
  per call, package this combination as an agent definition (`model: opus`,
  `effort: medium`, deliberation instruction in the body) and dispatch that
  agent type.
- **Avoid Fable as much as possible** (for cost and speed). The orchestrator
  itself is Fable, so the final judgment can usually be made at your own desk.
  Assigning Fable to a subagent is the exception, reserved for when the
  delegated task alone demands the highest grade of judgment.
- When in doubt, dispatch one tier cheaper, verify the result yourself (as the
  orchestrator), and if it falls short, upgrade and re-delegate.

## ★red→green and the full gate are per *request* (not per process)

Proving red, and getting the full gate (typecheck / lint / test / build /
verify, etc.) to green, happens **as a rule in one cycle per request (one
request from the user)**. Do not run the full gate at every workflow stage,
every subagent, or every intermediate commit (that wastes tokens and time and
adds nothing to the guarantee of the request-wide green).

- **Proving red**: once at the start of the request (for fix-type work,
  reproducing the failure). Do not repeat it per subtask.
- **Checking intermediate results**: instruct delegates to run **only the
  minimal local checks** (typecheck of the touched files, the single target
  spec, etc.). Do not put the full suite or the build into the brief.
- **Proving green**: after integrating all changes, run **the full gate
  once**. In a workspace whose landing path mechanically enforces the gate,
  treat that as the final single run and do not duplicate it beforehand (the
  concrete full-gate commands are defined by each workspace's CLAUDE.md; this
  skill does not spell them out).
- If the final gate fails, the loop of fix → full gate again is of course
  allowed. What is forbidden is "running it per stage as insurance when there
  is no sign of failure."

## The delegation brief

Each subagent's prompt must contain at least:

1. **Purpose** (what must be known / changed for the work to count as done)
2. **Scope boundary** (where it may and may not touch; state the project's
   iron rules explicitly, e.g. no direct commits to the canonical branch)
3. **The shape of the deliverable to return** (findings with file paths, a
   diff, a verdict with its evidence, etc.)
4. **Verification scope** (only local checks are allowed; state explicitly
   that the orchestrator runs the full gate once per request after
   integration, to suppress the delegate's self-initiated full gate)

The subagent's final report is not visible to the user. **Always rewrite the
important findings and conclusions into your own final message.**

## The working pattern

1. On receiving a task, first decompose it and form a "delegation unit ×
   difficulty × model" table in your head
2. For fix-type work, prove red exactly once at the start of the request
   (delegating this is fine)
3. Launch independent investigations in parallel (multiple Agents in the same
   message)
4. Make implementation follow the isolated-space (worktree) discipline — when
   the project has a CLAUDE.md / skills such as `isolate-and-integrate`,
   direct the delegate to them in the brief
5. When results come back, cross-check them yourself before the next stage. At
   intermediate stages, require no more than local-check results
6. After integrating all changes, run the full gate once (or leave it to the
   landing path's mechanical gate) and use its output as the evidence of green
7. Write the integration and the final report yourself
