# crucible

See [AGENTS.md](AGENTS.md) for what this library is, its commands and its
development principles. It is the single source of truth for working in this
repository.

Three rules repeated here because each gates an action rather than describing
one.

**Backward compatibility is not owed before 1.0.** While the major version is
0 — the release in progress included — a change may break compatibility (a
renamed setting, a changed key, a dropped shim) rather than carry a legacy
alias for it. Two conditions: discuss each specific break with the maintainer
**before** making it, and say what breaks in `CHANGELOG.md`, marked
**Breaks:**. A name that leaves `tests/public_names.txt` is such a break.

**Names are reviewed before work is called done.** Every module, function,
class, constant and setting a change adds is listed and read once: does the
name say what it does, and does the same word already mean something else
here? The rule and its examples are in
[AGENTS.md](AGENTS.md#development-principles).

**A release is proved in an application before it is cut.** The library has
no end-to-end install of its own: a pre-release (`0.80.0rc1`) is published
first, an application built on it takes the pin and passes its own checks and
its end-to-end run, and only then is the release itself tagged. The steps are
in [AGENTS.md](AGENTS.md#releasing).
