#!/usr/bin/env bash
# Cut a release: stamp the version and the changelog, tag, push.
#
#   scripts/release.sh <major|minor|patch|X.Y.Z[rcN]> [--no-verify] [--no-push]
#
# The version in pyproject.toml is the source of truth; the annotated tag
# vX.Y.Z is what publishes it — pushed, it runs .github/workflows/publish.yml,
# which checks that the tag is the version and sits on main, runs the checks
# and uploads the files they built to PyPI as crucible-kit. A published version is never replaced, so
# the script refuses whatever could put a tag where a release must not be: a
# main that is not the remote's, a number below the current one, a
# pre-release of a version already released. SemVer 0.x: MINOR =
# features/breaking, PATCH = fixes.
# A pre-release (0.80.0rc1) is given whole and leaves the changelog's
# Unreleased section as it is: the notes are stamped by the release itself —
# and on a pre-release, major, minor and patch all mean the release it was of
# (0.80.0rc1 -> 0.80.0).

set -euo pipefail

REPO_DIR=$(cd "$(dirname "$0")/.." && pwd)
cd "$REPO_DIR"

BUMP=${1:-}
VERIFY=1
PUSH=1
shift || true
while [ $# -gt 0 ]; do
    case "$1" in
        --no-verify) VERIFY=0; shift ;;
        --no-push) PUSH=0; shift ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done
[ -n "$BUMP" ] || { echo "usage: release.sh <major|minor|patch|X.Y.Z[rcN]> [--no-verify] [--no-push]" >&2; exit 2; }

[ -z "$(git status --porcelain)" ] || { echo "working tree is dirty" >&2; exit 1; }
BRANCH=$(git rev-parse --abbrev-ref HEAD)
[ "$BRANCH" = main ] || { echo "releases are cut from main (on: $BRANCH)" >&2; exit 1; }
# The remote's main and tags, as they are now: a release is cut from exactly
# what is there, and a tag somebody else pushed is seen before it is made twice.
git fetch --quiet --tags origin main
[ "$(git rev-parse HEAD)" = "$(git rev-parse refs/remotes/origin/main)" ] || {
    echo "main is not origin's main — pull or push first, so the tag lands on what is published" >&2
    exit 1
}

CURRENT=$(uv version --short)
# The numbers of the release the current version is, or is a pre-release of.
IFS=. read -r MAJ MIN PAT <<EOF
$(printf '%s' "$CURRENT" | sed -E 's/^([0-9]+\.[0-9]+\.[0-9]+).*/\1/')
EOF
case "$BUMP" in
    major|minor|patch)
        if [ "$CURRENT" != "$MAJ.$MIN.$PAT" ]; then
            NEW="$MAJ.$MIN.$PAT"  # on a pre-release, the next release is the one it was of
        elif [ "$BUMP" = major ]; then NEW="$((MAJ + 1)).0.0"
        elif [ "$BUMP" = minor ]; then NEW="$MAJ.$((MIN + 1)).0"
        else NEW="$MAJ.$MIN.$((PAT + 1))"
        fi ;;
    *) printf '%s' "$BUMP" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+((a|b|rc)[0-9]+)?$' \
           || { echo "bad bump: $BUMP" >&2; exit 2; }
       NEW=$BUMP ;;
esac
git rev-parse -q --verify "refs/tags/v$NEW" >/dev/null && { echo "tag v$NEW already exists" >&2; exit 1; }
# The release a version is, or is a pre-release of.
NEW_RELEASE=$(printf '%s' "$NEW" | sed -E 's/^([0-9]+\.[0-9]+\.[0-9]+).*/\1/')
PRERELEASE=0
[ "$NEW" = "$NEW_RELEASE" ] || PRERELEASE=1
LOWEST=$(printf '%s\n%s\n' "$MAJ.$MIN.$PAT" "$NEW_RELEASE" | sort -V | head -n 1)
[ "$LOWEST" = "$MAJ.$MIN.$PAT" ] || { echo "$NEW is below the current version ($CURRENT)" >&2; exit 1; }
if [ "$PRERELEASE" = 1 ] && git rev-parse -q --verify "refs/tags/v$NEW_RELEASE" >/dev/null; then
    echo "v$NEW_RELEASE is released: $NEW would be a pre-release of a version already out" >&2
    exit 1
fi

# Release notes gate: an Unreleased section must actually say something.
NOTES=$(awk '/^## Unreleased/{f=1; next} /^## /{f=0} f' CHANGELOG.md \
    | grep -v '^[[:space:]]*$' | grep -v '_Nothing yet._' || true)
[ -n "$NOTES" ] || { echo "CHANGELOG.md 'Unreleased' is empty — write the release notes first" >&2; exit 1; }

if [ "$VERIFY" = 1 ]; then
    make lint
    make test
fi

# From here files change: whatever stops the script before the commit puts
# them back, so a failed run can simply be run again.
STAMPED="CHANGELOG.md pyproject.toml uv.lock"
# shellcheck disable=SC2086  # the list is a list: splitting is intended
trap 'git checkout -- $STAMPED' ERR

if [ "$PRERELEASE" = 0 ]; then
    python3 - "$NEW" "$(date +%Y-%m-%d)" <<'EOF'
import sys
version, date = sys.argv[1:3]
path = "CHANGELOG.md"
text = open(path, encoding="utf-8").read()
marker, placeholder = "## Unreleased", "_Nothing yet._"
head, _, rest = text.partition(marker)
notes, section, older = rest.partition("\n## ")
text = f"{head}{marker}\n\n{placeholder}\n\n## v{version} — {date}{notes}{section}{older}"
open(path, "w", encoding="utf-8").write(text)
EOF
fi

uv version --quiet --no-sync "$NEW"
uv sync --all-extras --quiet
REPORTED=$(uv run --no-sync python -c "import crucible; print(crucible.__version__)")
if [ "$REPORTED" != "$NEW" ]; then
    echo "crucible reports version $REPORTED after stamping $NEW; aborting" >&2
    false
fi

# shellcheck disable=SC2086
git add $STAMPED
git commit -m "release v$NEW"
trap - ERR
git tag -a "v$NEW" -m "crucible v$NEW"
echo "tagged v$NEW"
# --atomic: main and the tag go together or not at all. Without it a main the
# remote refuses still leaves the tag pushed, and the tag is what publishes.
if [ "$PUSH" = 1 ]; then
    git push --atomic origin main "v$NEW"
    echo "pushed — the publish workflow uploads crucible-kit $NEW to PyPI"
else
    echo "not pushed (--no-push); run: git push --atomic origin main v$NEW"
fi
