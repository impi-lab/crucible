# Security policy

## Reporting a vulnerability

Report privately, not in a public issue: use **Report a vulnerability** on the
repository's Security tab (GitHub private vulnerability reporting). If that is
not available to you, open an issue that says only "security — please contact
me" and leave the details out; a maintainer will reach you.

Include what you can: the version of `crucible-kit`, the runtime and the
gateways the application runs, how the runtime's process is confined (not at
all, Landlock, gVisor), and the steps. A proof of concept is welcome; running
it against somebody else's deployment is not.

You will get an acknowledgement within a week. Fixes ship as a release with a
`CHANGELOG.md` entry that names the issue; credit is given unless you ask
otherwise.

## Supported versions

The current minor release line only. The major version is 0: a fix may change
behaviour or a setting rather than carry a compatible shim, and the changelog
says what changed.

## What counts

In scope is anything that crosses a boundary the library says it holds: a
tool running for an agent, a conversation or a person that was not given it;
a confirmation that can be answered without the human it was put to; a
credential value reaching the model or a log; a runtime's process reaching
outside the scope it was confined to; a caller of a gateway acting as another;
one conversation reading another's files or memory. The boundaries are
described where they are built — [docs/architecture.md](docs/architecture.md),
[docs/building-an-app.md](docs/building-an-app.md) and the gateways' pages —
and, for a whole deployment, in the reference application's
[threat model](https://github.com/rsuchkov/impi-agent/blob/main/docs/security.md).

Out of scope: what an application composes on top of the library and does
not hold itself (its own tools, its own settings, who it lets in); a model
doing what its instructions allowed; denial of service by someone already
permitted to talk to the agent.
