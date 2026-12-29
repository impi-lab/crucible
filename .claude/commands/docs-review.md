---
description: Review whether the docs, the changelog and the README still say what the code does — findings only, no edits
argument-hint: "[base ref — default: the last release tag]"
---

Review the documentation of a change for accuracy. Do not edit files; report
findings.

The docs are read by people building an application on the library, and by
the agents of such applications: the reference application's support agent
answers its operators from these pages, so a stale sentence becomes a wrong
answer in somebody's chat.

## Scope

- Base: `$ARGUMENTS` if given, else the last release tag
  (`git describe --tags --abbrev=0 --exclude 'v*[a-z]*'` — a pre-release is
  not a base).
- The change is `git diff <base>` (commits since the base and the working tree)
  plus untracked files.
- Rules: `AGENTS.md` (*Commits and changes*: the changelog rule) and
  `CLAUDE.md` (breaks are named in the changelog).

## What to check

Cite `file:line` for every finding and say what the text should say instead.

1. **`CHANGELOG.md` → `## Unreleased` against the code.** Written for someone
   building on the library.
   - Every setting, class, function, default, URL shape and file path it names
     exists with that name and that default (`grep` the code).
   - Every change an application or its operator can see has a bullet
     (features, fixes, behaviour changes; not internal refactors).
   - Every break is marked **Breaks:** and says what to do. Hunt for breaks the
     changelog omits: a name gone from `tests/public_names.txt`, removed or
     renamed settings and env vars, changed URL or path shapes, changed
     defaults, refused input that used to be accepted, a changed frame or
     response of a gateway, a store migration.
2. **Settings ↔ docs.** Every settings field added or changed
   (`src/crucible/config/`) is described where the docs speak of that
   subsystem, with the right default. Nothing documented has disappeared from
   the code. (The operator's reference of every setting is the reference
   application's page, in its own repository: say in the report which
   settings changed, so that page can follow.)
3. **Stale statements in `docs/*.md`, `README.md`, `AGENTS.md`,
   `SECURITY.md`.** For every name, path, key or behaviour the diff removed
   or changed, grep the docs for the old one. Check examples still work as
   written: an import a Python example shows is held by
   `tests/test_public_names.py`, the rest is yours.
4. **Indexes and links.** `docs/README.md` and `README.md` list every page in
   `docs/` with a one-line description. A relative link resolves from the
   file it is written in; a link to the reference application's pages is an
   absolute URL, since they live in another repository — and so is every
   link in `README.md`, which is also the package's page on PyPI.
5. **Docstrings an application's author will read as truth** — module and
   public class docstrings in the diff that describe behaviour: do they match
   the code?
6. **Writing rules.** English only. Neutral example names (`assistant`,
   `alice`, `<agent>`), no personal data, no real hosts, IPs or tokens. Docs
   describe the current state, not the history of how it got there (that is
   the changelog's job). The library's pages speak of the library: where one
   tells an application's command or setting, it says whose it is.

## Output

A numbered list, grouped as *Changelog*, *Settings*, *Docs*, *Docstrings*.
Each finding: `file:line` — the wrong or missing statement — what it should
say. Then one short paragraph of what you checked and found accurate, and the
list of settings and gateway shapes that changed, for the applications' docs
to follow.
