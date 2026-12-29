#!/usr/bin/env bash
# Cut a release: stamp the version and the changelog, tag, push.
#
#   scripts/release.sh <major|minor|patch|X.Y.Z[rcN]> [--no-verify] [--no-push]
#
# The version in pyproject.toml is the source of truth; the annotated tag
# vX.Y.Z is what publishes it — pushed, it runs .github/workflows/publish.yml,
# which checks the tag against the version, runs the checks and uploads
# crucible-kit to PyPI. SemVer 0.x: MINOR = features/breaking, PATCH = fixes.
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
PRERELEASE=0
printf '%s' "$NEW" | grep -Eq '(a|b|rc)[0-9]+$' && PRERELEASE=1

# Release notes gate: an Unreleased section must actually say something.
NOTES=$(awk '/^## Unreleased/{f=1; next} /^## /{f=0} f' CHANGELOG.md \
    | grep -v '^[[:space:]]*$' | grep -v '_Nothing yet._' || true)
[ -n "$NOTES" ] || { echo "CHANGELOG.md 'Unreleased' is empty — write the release notes first" >&2; exit 1; }

if [ "$VERIFY" = 1 ]; then
    make lint
    make test
fi

if [ "$PRERELEASE" = 0 ]; then
    python3 - "$NEW" "$(date +%Y-%m-%d)" <<'EOF'
import sys
version, date = sys.argv[1:3]
path = "CHANGELOG.md"
text = open(path).read()
marker, placeholder = "## Unreleased", "_Nothing yet._"
head, _, rest = text.partition(marker)
notes, section, older = rest.partition("\n## ")
text = f"{head}{marker}\n\n{placeholder}\n\n## v{version} — {date}{notes}{section}{older}"
open(path, "w").write(text)
EOF
fi

uv version --quiet --no-sync "$NEW"
uv sync --all-extras --quiet
REPORTED=$(uv run --no-sync python -c "import crucible; print(crucible.__version__)")
if [ "$REPORTED" != "$NEW" ]; then
    echo "crucible reports version $REPORTED after stamping $NEW; aborting" >&2
    git checkout -- CHANGELOG.md pyproject.toml uv.lock
    exit 1
fi

git add CHANGELOG.md pyproject.toml uv.lock
git commit -m "release v$NEW"
git tag -a "v$NEW" -m "crucible v$NEW"
echo "tagged v$NEW"
if [ "$PUSH" = 1 ]; then
    git push --follow-tags
    echo "pushed — the publish workflow uploads crucible-kit $NEW to PyPI"
else
    echo "not pushed (--no-push); run: git push --follow-tags"
fi
