---
description: Full pre-release review — the gate, architecture, docs and security in parallel, with one consolidated report
argument-hint: "[base ref — default: the last release tag]"
---

Run every review this repository has over one change, then hand back one
report. Do not edit repository files.

Base: `$ARGUMENTS` if given, else the last release tag
(`git describe --tags --abbrev=0 --exclude 'v*[a-z]*'` — a pre-release is
  not a base). Pass the same base to every part.

## 1. Gate

Run `make lint` and `make test`; if the change touches the store
(`src/crucible/store/`, a migration, a store test), also `make test-mongo`,
`make test-postgres` and `make test-mysql`, at once. If any fails, report it
first; still run the rest — the reviews are worth having either way.

## 2. In parallel

Start these at once, as subagents, and do not duplicate their work yourself.
Tell each that scratch space shared with other sessions is not theirs to read
or clean: it makes its own with `mktemp -d`.

- **Architecture** — a subagent that reads `.claude/commands/arch-review.md`
  and follows it with the base above.
- **Docs** — a subagent that reads `.claude/commands/docs-review.md` and follows
  it with the base above.
- **Security** — the `security-review` skill (invoke it through the Skill
  tool), over the same change. Tell it what the library says it holds is
  written in `SECURITY.md` (*What counts*) and where the boundaries are
  built: a finding those pages list as a known limit is not new, one that
  contradicts what they say holds is.

## 3. What this review cannot see

The library has no end-to-end install of its own. Whether a real runtime
still takes a turn through a real gateway, under the confinement a deployment
uses, is proved in an application: publish a pre-release
(`scripts/release.sh X.Y.ZrcN`), let the reference application take the pin
and pass its own gate and end-to-end run, and say in the report whether that
has been done for this change — and if not, that it is owed before the
release is cut.

## 4. Report

One consolidated report:

- **Gate** — each command, pass/fail, with failing output.
- **Findings** — the three reviews merged and de-duplicated, ranked
  must-fix first: `file:line` — what — why — smallest fix — which review found
  it.
- **Proved in an application** — yes, with the pre-release's version, or owed.
- **Release readiness** — one sentence: what blocks a release, if anything.
