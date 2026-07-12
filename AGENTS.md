# Agent Entry Point

Read [`CLAUDE.md`](CLAUDE.md) before inspecting or editing product code. It is
the canonical, agent-neutral policy for repository placement, worktrees,
reports, verification, and landing. The filename is retained for Claude Code
compatibility; Codex must follow the same policy and process.

For every non-trivial change to `source/`:

1. Run the `orient-before-edit` procedure over both `reports` and `source`.
2. Use the repository-local skills exposed under `.agents/skills/` (the Codex
   discovery surface for the canonical bodies in `.claude/skills/`), especially
   `isolate-and-integrate` and `verify-before-land`.
3. Create a purpose-named worktree through `make wt-new`; never edit
   `source/main` directly.
4. For fixes, start with the `fix-as-poc` procedure and create the problem
   ticket under `reports/<purpose>/README.md` before editing product code.
5. Record the purpose, evidence, acceptance criteria, and result under
   `reports/<purpose>/README.md`. Apply the zero-knowledge evidence rule in
   `CLAUDE.md` to every report and promoted document.
6. Run the full gate and consumer-side verification before landing through
   `make wt-land`.
7. Run `make submodule-sync` after landing so the orchestrator records the new
   `source` commit.

Product-specific conventions belong in `source/AGENTS.md` and
`source/README.md`. Read both after creating the worktree and before editing.
They supplement, and do not replace, the orchestration policy above.

## Codex execution notes

- Treat the skills in `.agents/skills/` as mandatory when their trigger applies;
  they are shared with Claude through symlinks, so there is one canonical body.
- `.claude/workflows/feature-development.js` is a reusable orchestration
  blueprint. Codex may reproduce its investigate → implement → verify stages
  with its own planning and agent tools, while preserving one worktree and one
  report per purpose.
- If Codex cannot run a verification layer or lacks a required live consumer,
  record the gap and report the work as pending or red. Do not land it or call
  it complete.
- Changes to this orchestration repository itself are not product changes and
  do not require a `source/` worktree. Keep them narrowly scoped and verify the
  affected scripts, links, and documentation directly.
