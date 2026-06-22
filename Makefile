# Makefile — front door for the orchestration workspace.
#
# Governs the source -> worktrees -> cherry-pick workflow (the wt-* scripts) and
# delegates build/test/lint/dev into the product repo (source/). Run `make` for
# help.

SHELL := /bin/bash
.DEFAULT_GOAL := help

# Feature branch name for the worktree targets, e.g. `make wt-new b=feat/foo`.
b ?=

.PHONY: help wt-new wt-land wt-remove wt-list \
        install build typecheck lint test ci \
        dev fixture dev-fixture \
        submodule-sync

help: ## Show this help
	@grep -hE '^[a-zA-Z][a-zA-Z _-]*:.*?## ' $(MAKEFILE_LIST) \
		| awk 'BEGIN{FS=":.*?## "}{printf "  \033[36m%-26s\033[0m %s\n", $$1, $$2}'

# --- Workflow: source -> worktrees -> cherry-pick ---------------------------

wt-new: ## Cut a worktree from source/main:  make wt-new b=feat/<purpose>
	@test -n "$(b)" || { echo "usage: make wt-new b=feat/<purpose>"; exit 2; }
	@scripts/wt-new.sh "$(b)"

wt-land: ## Cherry-pick a worktree onto source/main:  make wt-land b=feat/<purpose>
	@test -n "$(b)" || { echo "usage: make wt-land b=feat/<purpose>"; exit 2; }
	@scripts/wt-land.sh "$(b)"

wt-remove: ## Remove a worktree (keep=1 keeps branch, force=1 discards uncommitted work):  make wt-remove b=feat/<purpose>
	@test -n "$(b)" || { echo "usage: make wt-remove b=feat/<purpose> [keep=1] [force=1]"; exit 2; }
	@scripts/wt-remove.sh "$(b)" $(if $(keep),,--delete-branch) $(if $(force),--force,)

wt-list: ## List the worktrees registered on source/
	@scripts/wt-list.sh

# --- Product (delegates into source/) ---------------------------------------
#
# `source/` is the product — whatever you wire in. The orchestrator stays
# toolchain-agnostic by delegating to make targets that source/ defines
# (install / typecheck / lint / test / build / dev / fixture); source/'s own
# Makefile maps them onto its toolchain. Reach any other product-specific target
# directly with `make -C source <target>`.

install: ## Install source/ dependencies
	@$(MAKE) -C source install

build typecheck lint test: ## Run the matching gate step in source/  (build|typecheck|lint|test)
	@$(MAKE) -C source $@

ci: ## typecheck + lint + test + build in source/ (the gate)
	@$(MAKE) -C source typecheck
	@$(MAKE) -C source lint
	@$(MAKE) -C source test
	@$(MAKE) -C source build

dev: ## Run the product's dev stack (delegates to source/)
	@$(MAKE) -C source dev

# --- Verification fixture ---------------------------------------------------
#
# A disposable, deterministic sandbox for the verify-before-land skill. The
# orchestrator owns the entry point; source/ owns the implementation.

fixture: ## Bootstrap a disposable verification sandbox (delegates to source/):  make fixture [dir]
	@scripts/fixture.sh "$(dir)"

dev-fixture: fixture ## Bootstrap the fixture, then bring up the dev stack
	@$(MAKE) -C source dev

# --- Submodule bookkeeping --------------------------------------------------

submodule-sync: ## Record source's current commit in this repo (after lands)
	@git add source
	@git diff --cached --quiet -- source \
		&& echo "submodule already current ($$(git -C source rev-parse --short HEAD))" \
		|| git commit -m "chore: bump source submodule to $$(git -C source rev-parse --short HEAD)"
