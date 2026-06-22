export const meta = {
  name: 'feature-development',
  description: 'Investigate -> implement -> verify a set of feature areas in parallel, honoring the worktree -> cherry-pick discipline',
  phases: [
    { title: 'Investigate', detail: 'Read-only analysis of source/ to find gaps per feature area' },
    { title: 'Implement', detail: 'Draft pure-domain logic and tests per feature (one worktree per purpose)' },
    { title: 'Verify', detail: 'Check architecture + consumer-side integration against the gate' },
  ],
}

// ---------------------------------------------------------------------------
// Parameterized skeleton. This is a FOUNDATION, not a turnkey run.
//
// Pass the feature list via `args` (an array, or { features: [...] }). Each
// feature: { key, area, goal } where `area` lists the paths/files to read and
// `goal` is the outcome in one or two sentences.
//
//   Workflow({ name: 'feature-development', args: [
//     { key: 'change-filter', area: '<paths in source/ to read, e.g. domain + UI>', goal: '...' },
//   ]})
//
// Discipline every spawned agent must obey (see CLAUDE.md):
//   - Pure domain logic (no runtime deps, no UI imports) lives in source/'s
//     domain layer; its consumers live in source/'s UI / API / other layers.
//   - The gate is `make ci` (typecheck + lint + test + build), run BEFORE commit.
//   - Follow source/'s own architecture & naming conventions (see CLAUDE.md and
//     source/'s docs).
//   - Real changes go through a worktree (`make wt-new b=feat/<key>`), not main.
//   - A change is green only once it is proven AT THE CONSUMER side. See the
//     `verify-before-land` skill. The Verify phase here enforces that.
//
// The Investigate phase is read-only and safe to run as-is. The Implement phase
// below drafts code; to make it land, extend each implement stage to drive the
// worktree flow (cut `make wt-new`, write into worktrees/feat/<key>, run the
// gate there, commit) and then `make wt-land` each branch sequentially so
// cherry-pick conflicts get human judgment.
// ---------------------------------------------------------------------------

const FEATURES = Array.isArray(args) ? args : (args && args.features) || []

if (FEATURES.length === 0) {
  log('No features passed. Provide args as an array of { key, area, goal }.')
  return { error: 'no-features', usage: '{ key: string, area: string, goal: string }[]' }
}

const INVESTIGATION_SCHEMA = {
  type: 'object',
  properties: {
    feature: { type: 'string' },
    findings: { type: 'object' },
    gaps: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          where: { type: 'string' },
          issue: { type: 'string' },
          severity: { type: 'string', enum: ['high', 'medium', 'low'] },
        },
        required: ['where', 'issue', 'severity'],
      },
    },
    actionItems: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          file: { type: 'string' },
          action: { type: 'string', enum: ['create', 'modify'] },
          description: { type: 'string' },
          consumer: { type: 'string' },
        },
        required: ['file', 'action', 'description'],
      },
    },
  },
  required: ['feature', 'findings', 'actionItems'],
}

const VERIFY_SCHEMA = {
  type: 'object',
  properties: {
    verified: { type: 'boolean' },
    issues: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          feature: { type: 'string' },
          issue: { type: 'string' },
          fix: { type: 'string' },
          consumerProven: { type: 'boolean' },
        },
        required: ['feature', 'issue', 'fix'],
      },
    },
  },
  required: ['verified', 'issues'],
}

// --- Investigate -----------------------------------------------------------
phase('Investigate')

const investigations = await parallel(
  FEATURES.map(f => () =>
    agent(
      `Investigate the "${f.key}" feature area in the product at source/.

Goal: ${f.goal}
Read (read-only) these paths and any files they reference: ${f.area}

Determine:
1. Which pure-domain functions belong in source/'s domain layer (no UI/runtime deps).
2. Which consumers (the UI / API / other layers) must change, and how.
3. The full state matrix the change must cover (every status/variant x every
   place it renders) and any state with no defined label/empty-state/fallback.
4. Naming or layering risks per source/'s conventions (grab-bag names, barrel
   imports, env read outside the entry point).

Report findings, gaps (with severity), and concrete action items. For each
action item, name the consumer that will exercise it.`,
      { label: `investigate:${f.key}`, phase: 'Investigate', schema: INVESTIGATION_SCHEMA }
    )
  )
)

log(`Investigated ${investigations.filter(Boolean).length}/${FEATURES.length} feature areas`)

// --- Implement -------------------------------------------------------------
phase('Implement')

const implementations = await parallel(
  FEATURES.map((f, i) => () =>
    agent(
      `Draft the implementation for "${f.key}" in the product at source/.

Goal: ${f.goal}
Investigation result: ${JSON.stringify(investigations[i]?.findings ?? {}, null, 2)}
Action items: ${JSON.stringify(investigations[i]?.actionItems ?? [], null, 2)}

Constraints:
- Pure domain logic goes in source/'s domain layer: no UI imports, no runtime
  deps, fully unit-testable. Ship a co-located *.spec covering edge cases and
  the full state matrix, not only the happy path.
- The consumer wiring (the UI / API / other layers) is part of THIS draft, not
  a later step. A domain module no consumer exercises is not done.
- Follow source/'s naming & layering conventions; read env only at the entry point.

Return the complete source for every file you create or modify (domain modules,
their specs, and the consumer-side wiring), each under a clear path header.`,
      { label: `implement:${f.key}`, phase: 'Implement' }
    )
  )
)

log(`Drafted ${implementations.filter(Boolean).length}/${FEATURES.length} implementations`)

// --- Verify ----------------------------------------------------------------
phase('Verify')

const verifyResult = await agent(
  `Review the investigation findings and implementation drafts for these features:

${FEATURES.map((f, i) => `- ${f.key}: ${f.goal}\n  draft:\n${implementations[i] ?? '(none)'}`).join('\n\n')}

For each feature, verify against CLAUDE.md and the verify-before-land skill:
- Pure-domain modules have no UI/runtime dependencies and full test coverage,
  including the state matrix (no unhandled status, no missing empty state).
- The change is actually wired into a CONSUMER (a UI / API / other layer) and
  would round-trip there — the published API/alias/token resolves, the real
  screen does not break. Set consumerProven=false for any feature whose proof
  stops at the library boundary.
- No naming or layering violations per source/'s conventions.

A feature with consumerProven=false is NOT verified. Report honestly.`,
  { label: 'verify:architecture', phase: 'Verify', schema: VERIFY_SCHEMA }
)

log(`Verification: ${verifyResult?.verified ? 'PASSED' : 'issues found'}`)

return {
  investigations: investigations.filter(Boolean),
  implementations: implementations.filter(Boolean).length,
  verification: verifyResult,
  next: 'Land each verified feature via `make wt-new` -> gate -> commit -> `make wt-land`.',
}
