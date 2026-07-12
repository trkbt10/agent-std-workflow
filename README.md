# Orchestration workspace

A template workspace that separates the **product** from the **process**. The
product is whatever you wire into `source/` (any language or stack); this
repository is the orchestrator that governs how changes reach it. The full
methodology — layout, roles, and the step-by-step flow — is in
[`CLAUDE.md`](CLAUDE.md).

- **`source/`** — the canonical product repository, tracked here as a **git
  submodule** so this repo records its commit. Add your product here with
  `git submodule add <url> source`. See `source/README.md` once populated.
- **`worktrees/`** — isolated working trees cut from `source/`, one per feature
  (gitignored). Work happens here; only finished, verified commits are
  cherry-picked back into `source/main`.
- **`requirements/`** — forward-looking contracts, one requirement per file
  (`RNN-<summary>.md`), each tracking its implementation status.
- **`reports/`** — PoC code and findings, named by purpose. Not-yet-settled
  inquiry.
- **`docs/`** — settled documentation for shipped features, promoted from
  `reports/`.
- **`scripts/`** — helpers for the worktree → cherry-pick flow and the
  verification fixture.

The **`Makefile`** is the front door for everything below; run `make` to list
targets. The workflow is encoded once as skills under
[`.claude/skills/`](.claude/skills) (`orient-before-edit`, `isolate-and-integrate`,
`fix-as-poc`, `capture-report`, `requirement-status`, `verify-before-land`) and
exposed to Codex through [`.agents/skills/`](.agents/skills). Claude starts from
`CLAUDE.md`; Codex starts from [`AGENTS.md`](AGENTS.md), which points back to the
same canonical policy. Reusable orchestration blueprints live under
[`.claude/workflows/`](.claude/workflows).

## First-time setup

This is a template: `source/` starts empty. Wire in your product, then install:

```bash
git submodule add <product-repo-url> source
make install            # install source/ dependencies
make ci                 # typecheck + lint + test + build (in source/)
```

## Daily flow

```bash
# Start a feature in isolation, then land it on source/main
make wt-new    b=feat/my-thing
#   …work in worktrees/feat/my-thing, commit there, pass `make ci`…
make wt-land   b=feat/my-thing
make wt-remove b=feat/my-thing      # removes the worktree and deletes the branch
make submodule-sync                 # record source's new commit in this repo
```

Bring the product's dev stack up with `make dev` (it delegates to `source/`).
Any product-specific target lives in `source/` — run it with
`make -C source <target>`.

## Verifying a change

Before landing UI- or contract-facing work, run the `verify-before-land` skill:
extract the deliverable's surface deterministically from source, hand it to blind
multi-persona agents, and judge against pre-written ground truth. `make fixture`
bootstraps a disposable, deterministic sandbox so the visual layer has a real,
running product to inspect.

## The non-negotiables

- Never edit `source/main` directly — always go through a worktree.
- Every fix is a PoC: raise a `reports/<purpose>/README.md` ticket, prove
  red→green in a worktree, then cherry-pick.
- 1 worktree = 1 purpose. A pre-existing red that surfaces during the gate goes
  to its own worktree + report.
- A change is green only once it passes **where it is actually consumed**, not
  just where the library is defined.

See [`CLAUDE.md`](CLAUDE.md) for the reasoning behind each of these.
