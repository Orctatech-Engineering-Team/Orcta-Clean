#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
TOOL="$ROOT/.build/artifacts/sparkle/Sparkle/bin/generate_keys"
REPOSITORY="Orctatech-Engineering-Team/Orcta-Clean"

if ! command -v gh >/dev/null 2>&1; then
    echo "Install GitHub CLI (gh) first: https://cli.github.com/" >&2
    exit 1
fi
if ! gh auth status --hostname github.com >/dev/null 2>&1; then
    echo "Authenticate GitHub CLI with repository access: gh auth login" >&2
    exit 1
fi
if [ ! -x "$TOOL" ]; then
    echo "Sparkle tools are missing. Run 'swift package resolve' first." >&2
    exit 1
fi

umask 077
KEY_DIR="$(mktemp -d "${TMPDIR:-/tmp}/orcta-clean-sparkle-key.XXXXXX")"
KEY_FILE="$KEY_DIR/private-key"
trap 'rm -rf "$KEY_DIR"' EXIT HUP INT TERM

"$TOOL" --account orcta-clean -x "$KEY_FILE"
gh secret set SPARKLE_PRIVATE_KEY --repo "$REPOSITORY" < "$KEY_FILE"
echo "Configured SPARKLE_PRIVATE_KEY for $REPOSITORY."
