# Project Policy and Working Method

**Orchestration repository.** This file defines the **placement rules** and the
**working flow**. Read it before you write any code.

## Directory layout

```
workspace/                  ← the orchestration repository (this .git)
├── CLAUDE.md                ← this file: policy and method (canonical)
├── README.md                ← English overview + quick start
├── Makefile                 ← the front door of the flow (run `make` for the target list)
├── scripts/                 ← helpers for the worktree flow (wt-*.sh) and the verification fixture
├── requirements/            ← ★ requirement specs as the final goal (forward-looking contracts)
│   └── RNN-<summary>.md      ← one requirement per file; track its status here
├── docs/                    ← ★ settled documentation (formal docs for shipped features)
│   └── <feature>/...         ← present-tense feature docs "promoted" from reports
├── reports/                 ← PoCs and investigation reports (deliverables / not-yet-settled inquiry)
│   └── <reportName>/...      ← reportName reads as the "purpose"
├── source/                  ← ★ the canonical product repository (git submodule)
└── worktrees/               ← ★ isolated working space (git worktrees cut from source)
```

`source/` is a **git submodule** (see `.gitmodules`). The orchestrator records
*which commit* of it as a gitlink. When a land advances `source/main`, update the
gitlink with `make submodule-sync`.
`worktrees/` holds throwaway worktrees of source and is excluded via
`.gitignore`. What is version-controlled here is the policy, the method, the
scripts, the settled docs under `docs/`, the deliverables under `reports/`, and
the source gitlink.

## Roles

| Place           | Role                                                                       |
| --------------- | -------------------------------------------------------------------------- |
| `source/`       | The **canonical** product — whatever you wire in (any stack). `main` is the release-bound history. |
| `worktrees/`    | The **isolated working space**, one worktree per feature. Cut a branch from `source` and work there. |
| `requirements/` | The **final contract**. Declares what the product as a whole must satisfy, one requirement per file, and tracks its status (unknown / not-started / partial / shipped). Forward-looking. |
| `reports/`      | The **deliverables** of PoCs, measurements, and investigations (not-yet-settled inquiry). Produced inside a worktree. |
| `docs/`         | **Settled documentation**. The formal docs of shipped features (promoted from `reports/`). |

`requirements/` and `reports/` / `docs/` differ in *tense*:
`requirements/` is the **future (the final goal)**, `reports/` is the
**present investigation**, `docs/` is the **currently shipped feature**. Work
flows requirement → individual PoC (reports) → ship (docs), and at each stage you
update the status field of `requirements/RNN-*.md`.

## Working flow (worktree → cherry-pick)

Always do feature work and verification in an isolated worktree cut from
`source`, and take only the settled result into `source/main` by **cherry-pick**.
By never touching `main` directly, the canonical history stays clean.

The entry point for every operation is the **Makefile** (`scripts/wt-*.sh` are its
implementation). Just `make` prints the list. Operate through `make`, not by
calling the scripts directly.

```bash
# 1) Cut a feature-branch worktree from source/main (isolated in worktrees/<branch>)
make wt-new b=feat/<purpose>

# 2) Work and commit in the isolated space
cd worktrees/feat/<purpose>
#   …implement & test… (pass lint / typecheck / test)
git add -A && git commit -m "feat: …"

# 3) Take the commits into source/main by cherry-pick (land)
cd ../..                       # back to the orchestrator root
make wt-land b=feat/<purpose>

# 4) Tear down the isolated space (deletes the branch by default; keep=1 to retain)
make wt-remove b=feat/<purpose>

# 5) Record source's advanced HEAD into the orchestrator too
make submodule-sync

# Helpers
make wt-list                   # list the worktrees
make ci                        # typecheck + lint + test + build in source
make dev                       # bring up the product's dev stack (delegates to source/)
make fixture                   # bootstrap a disposable verification sandbox (for verify-before-land)
```

`make wt-land` cherry-picks the `main..<branch>` range onto `source/main`. On a
conflict, resolve inside `source/` and resume with
`git -C source cherry-pick --continue`.

### Why cherry-pick (not merge)

A worktree is a place for experiment and verification; if its trial-and-error
commits flowed straight into the canon, the history would turn muddy. By picking
only the settled changes onto `main`, `source/main` stays a **readable history**.
The worktree-side branch may be discarded after the land (it is a disposable
isolated space).

## Where reports go, and promotion to docs

Collect a PoC and its report under `reports/<reportName>/`. Name `reportName`
after the **purpose** of the inquiry (e.g. `reports/auth-token-refresh/`).
Keep the PoC code and the findings (`README.md` etc.) in the same directory;
build it inside a worktree and settle it here once complete.

`reports/` is the place for **not-yet-settled inquiry**. Once an inquiry is taken
into `source/main` and has shipped, **promote** its result to `docs/`: rewrite it
from the past-tense PoC investigation voice (e.g. "Next: …") into present-tense
**settled documentation** (what the shipped feature does, and where), and align
the references to the current `source/` layout. Do not leave shipped features
sitting in `reports/` forever (neglect breeds documentation drift). Keep auditing
the `docs/` documentation against `source/` as the source of truth.

### Zero-knowledge evidence rule for reports and docs

Every `reports/<purpose>/README.md` and `docs/<feature>/README.md` is evaluated
as a sealed evidence packet. The evaluator receives that one README only: no
repository checkout, other report, wiki, issue, pull request, or external site.
The text passes only if a reader new to the project can determine from that
packet what was investigated or shipped, which hardware and software were
involved, how the evidence was obtained, and what the result was.

This is a functional acceptance criterion, not a formatting preference:

- Define every proper noun and project-local term in one sentence at first use.
  This includes hardware models, chip code names, packages, branches, custom
  directories, scripts, sources of truth (SoTs), roles, and slots. Never assume
  that another README supplied the definition.
- Put the evidence for each material claim in the README. Include the relevant
  source or comment verbatim in a fenced block and identify its `path:line`.
  Saying that a comment or implementation exists is not evidence.
- Include reproduction commands and the actual captured output verbatim,
  including the prompt or invocation context, timestamp, and exit status. The
  reader must be able to evaluate the result without rerunning the experiment.
- Name every referent explicitly. Do not use phrases such as "the script above,"
  "the earlier item," or "this" when the noun can be stated.
- State only the current, evidence-backed account. Rewrite mistakes out of the
  document; do not preserve drafting history, correction narratives, PR status,
  handoff notes, or references to earlier versions of the prose.

Do not place cross-document links in these READMEs. This prohibition covers
other reports, docs, wikis, issues, pull requests, and external URLs, including
"Related" sections. If an outside fact is needed, reproduce the fact and its
evidence in the README. The only permitted pointers are files that are artifacts
of the same `reports/<purpose>/` directory (for example, a `poc/` script), and a
source `path:line` cited after the relevant lines have already been reproduced
verbatim in the README.

Do not write a quality claim that the README is "self-contained,"
"zero-knowledge readable," "independent," understandable without other
documents, or equivalent wording. The same ban applies to the related pull
request text, commit message, and handoff. Such a claim substitutes assertion
for missing evidence. If any such claim is written, discard that report work
unit and rewrite it from a fresh branch or a fresh draft; merely deleting the
claim is not remediation.

The completion test is literal: give only the README text to a reader with no
project context and ask what was examined, on which hardware, by which method,
and with what result. Any answer that requires another file means the README is
unfinished; inline the missing definition and evidence instead of adding a
link.

## The product (`source/`)

`source/` is the **canonical product — whatever you wire in**. The orchestration
method does not depend on its language, framework, or package layout; it depends
only on a small **delegation contract**. The orchestrator drives the product
through these `make` targets, which `source/`'s own Makefile (or an equivalent
shim) maps onto whatever toolchain the product uses:

- `install` … install the product's dependencies.
- `typecheck` / `lint` / `test` / `build` … the four steps `make ci` runs as the
  gate (the origin of trust). A step a product genuinely lacks may be a no-op
  target, but the target must exist so the gate is uniform.
- `dev` … bring up the product's dev stack.
- `fixture` … rebuild the deterministic verification sandbox (see below).

Everything else that is product-specific — the language, the package structure,
the framework, the architecture and naming conventions — lives in `source/` and
is documented in `source/README.md` / `source/AGENTS.md`, **not here**. Read
those to learn the actual shape before you edit; do not assume it from this file.

> The seed this template was extracted from happened to be a Bun monorepo
> (`packages/core` domain contracts + `packages/api` backend + `packages/web`
> frontend, behind a portless microfrontends proxy), and it enforced conventions
> like responsibility-named modules (no `shared` / `common` / `helper` / `util`),
> no barrel imports, and reading env only at the entry point. That is only *one
> example* of a `source/` — nothing in this orchestrator assumes it. Your
> `source/` declares its own stack and conventions; do not carry the seed's into
> a different product.

## Skills (this procedure is captured as skills)

The workflow is hardened into canonical skills under `.claude/skills/`. Claude
Code references them there; Codex discovers the same bodies through the
symlinks under `.agents/skills/`. `AGENTS.md` is Codex's repository entry point
and delegates the canonical policy back to this file, so the two agents follow
one process rather than two copies of it.

- `orient-before-edit` … before a non-trivial change to `source/`, learn the
  owner / the files to read first / the locations not to edit, then apply the
  change via worktree → cherry-pick. **`reports/` is included in the orient
  scope as well** (prior inquiries and problem tickets surface as
  knowledge_sources).
- `isolate-and-integrate` … the procedure and guardrails for taking a change to
  `source/` (feature, fix, or refactor) through worktree → cherry-pick. **If a
  pre-existing, unrelated inconsistency surfaces while running the gate, split
  it into a separate worktree.**
- `fix-as-poc` … fixes too (bug fixes, dependency drift, leftover renames) start
  by raising a problem ticket in `reports/<purpose>/README.md` (observation +
  cause + hypothesis + acceptance criteria + scope boundary), proving red→green
  in a worktree, and only then cherry-picking. Includes the chaining discipline
  that keeps **1 PoC = 1 purpose**.
- `capture-report` … the convention for collecting PoCs and findings under
  `reports/<purpose>/`.
- `requirement-status` … survey and update the multi-axis status of
  `requirements/RNN-*.md` against the current `source/` and `reports/`.
- `verify-before-land` … prove the change is **interpretable and actually works
  at the consumer side** before landing: extract the deliverable's surface
  deterministically from source, hand it to blind multi-persona agents, judge
  against pre-written ground truth, and block on FAIL. This is the procedure
  behind the iron rule "verified at the consumer side" below.
- `orchestrate` … at task start, keep the main context acting strictly as an
  orchestrator: delegate the actual work to subagents / workflows, assign the
  model and effort per subtask by difficulty (avoid Fable; prefer Opus /
  Sonnet), and run red→green plus the full gate **once per request**, not per
  stage. Opus 5 overthinks at high effort and above: dispatch judgment-heavy
  work at **medium effort with a deliberation instruction** instead — packaged
  as the `deliberate-opus` agent definition under `.claude/agents/`. This is
  the **Claude mode** of a three-mode family (see the two variants below);
  pick the mode the user names, defaulting to Claude mode.
- `orchestrate-codex` … the **Codex mode** variant: the main context plans and
  verifies while Codex (GPT-5.6 via the `codex` CLI; requires codex-cli
  >= 0.144, authed — check `codex login status`) owns every file edit under an
  objective per-task gate, dispatched through that skill's
  `scripts/codex-run.sh`. Routing: luna at `max` effort is the default for
  everything; sol only for tightly pinned logic-dense kernels (narrow view,
  overengineering tendency — forbid extras in the spec); terra is not chosen.
- `orchestrate-mixed` … the **Mixed mode** variant: route each task by shape
  to Claude subagents (Opus / Sonnet) or Codex executors (luna-max / sol),
  spending the two budgets deliberately; the orchestrator still owns plan,
  verification, integration, and the single per-request full gate. (Named
  *mixed* — the executor pools are mixed, not the method.)

(A skill body describes only the general *operation*; repo-specific commands and
paths like the ones above live here in CLAUDE.md.)

### Workflows (the orchestration foundation)

`.claude/workflows/` holds reusable multi-agent orchestration scripts run by the
**Workflow** tool. They are parameterized skeletons, not turnkey runs — adapt the
feature list (via `args`) and the prompts to the task at hand. Every agent the
workflow spawns must still obey this document's worktree → cherry-pick discipline
and the iron rules below.

- `feature-development.js` … the **investigate → implement → verify** pipeline.
  Investigate each feature area in parallel (read-only over `source/`), implement
  each in its own worktree, then verify against the full gate **including
  consumer-side integration**. This is the generalized backbone; specialize it
  per purpose.

### How to invoke orient concretely

```bash
indexion agent orient \
  --quiet --limit 8 --format json \
  --task "<failing command output, or the behavior you want to change, in 1–3 sentences>" \
  --output /tmp/orient.json \
  reports source
```

- Passing `reports source` as **two parallel arguments** is the key. The
  `reports/<purpose>/README.md` files then surface in the `knowledge_sources`
  section.
- Put "command + output + what you want to know" into `--task`. Relevant reports
  are pulled by vector match against this string.
- The resulting `likely_owners` is a ranking. Do not blindly trust rank 1; read
  it together with `required_preflight` and settle the domain owner inside
  `source/` yourself.
- After orienting, write the problem ticket into `reports/<purpose>/README.md`
  and quote the orient output in its diagnosis section (as evidence).

## Verifying with a fixture

`make fixture` bootstraps a **disposable, deterministic verification sandbox** so
the visual layer of `verify-before-land` has a real, running product to look at.
The orchestrator owns the *entry point*; the product owns the *implementation*
(`scripts/fixture.sh` delegates to source/'s `fixture` target). A fixture must be deterministic
(same data every run), disposable (rebuilt from scratch, never hand-edited), and
populate the exact states the verification needs. See `scripts/fixture.sh`.

## Iron rules

- Never edit `source/main` directly. Always go through a worktree (except the
  initial foundation commit).
- When changing a value or constant, decide by tracing **why that value** all the
  way to its purpose (do not jump to conclusions).
- Do not wrap things up "simply" and defer the problem; solve it correctly. The
  isolated space exists so you can chase correctness without fearing trials.
- Pass the gate (typecheck / lint / test / build) **before committing**, lint
  warnings included. Make `make ci` the origin of trust.
- **Every fix goes through a PoC too** (`fix-as-poc` skill). Bugs, dependency
  drift, leftover renames — raise a problem ticket in
  `reports/<purpose>/README.md` first, prove red→green in a worktree, then
  cherry-pick. Make no exception for "a light fix straight onto main" (only the
  truly self-evident one-line typo is excepted, as stated in the skill).
- **1 worktree = 1 purpose.** If another pre-existing problem surfaces during the
  gate, do not widen the task — split it into a separate worktree + separate
  report. Each report must repeat every fact and item of evidence it needs; do
  not cross-link the reports.
- **The moment you write "I'll proceed in a separate PoC" or "next action," it is
  unfinished.** The unit of this PoC *includes* that "separate PoC." Even if the
  library alone is green, the correctness of the library is not proven until it
  passes where it is **actually consumed and runs** at the consumer side
  (the screens, endpoints, or other packages that import it) — the published
  API, the alias / token
  resolution, layout breakage on the real screen can each go red only at the
  consumer. Writing "honestly, next time as a separate PoC" and stopping merely
  ships the problem into the future and violates `fix-as-poc`'s "solve correctly"
  principle. The unit you carve is the worktree boundary, **not the proof
  boundary**. The PoC is green only once consumer-side integration passes; report
  it as red until then. (`verify-before-land` is the procedure that makes this
  concrete.)
- **Stability is not correctness (lesson of a 2026-08-14 cognitive incident —
  a failure of the agent's judgment, not of the tooling).** Never let "the
  output is identical before and after a state transition" be the sole
  evidence of green in a verification. A screen that is permanently broken but
  stable passes exactly that check (in the incident, an implementation shipped
  a panel's table collapsed to vertical centering while its rect-equality
  tests stayed green). Judge the green of a layout or contract change against
  a reference anatomy — the deliverable consuming the source of truth the same
  way a known-good consumer does — never against mere invariance.
- **Do not reinterpret the requester's verification means or unit of work on
  your own (lesson of the same incident).** Never distort a request by
  substituting or adding steps it did not ask for (e.g. capturing screenshots
  nobody requested) in place of the unit the requester named (e.g. "take a
  full inventory, then handle it thoroughly"). If you judge that a step must
  be added, first articulate which words of the request that step answers to —
  before performing it.
