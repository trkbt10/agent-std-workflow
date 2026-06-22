---
name: capture-report
description: Use when capturing an investigation, PoC, measurement, or finding as a durable report. Create one directory per purpose with a self-contained README stating the question, method, and result, authored in isolation. Trigger on "write up the findings", "document this PoC".
---

# Capture an investigation as a purpose-named report

A report is a durable artifact: the evidence plus the conclusion, one directory
per **purpose**.

- **Name by purpose**, not by sequence — the directory name must tell a reader
  why it exists (never `test1/`).
- **Author in isolation.** If the work touches the product, build it in a
  throwaway working copy (the isolate → cherry-pick operation, the
  `isolate-and-integrate` skill) so experiments never reach the canonical
  branch; move the finished artifacts into the report afterward.
- **Self-contained README**, in order:
  1. **Purpose** — the question being answered.
  2. **Method** — what was built or measured, and how to reproduce it.
  3. **Result / Evidence** — the concrete outcome (numbers, captured output,
     pass/fail), enough to trust without rerunning.
  4. **Next steps** — only if concrete.

Prefer runnable snippets and real captured output over prose claims. Where to put
reports and how to commit them is project-specific — see the project's `CLAUDE.md`.
