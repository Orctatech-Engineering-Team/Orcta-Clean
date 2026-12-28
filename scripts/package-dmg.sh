#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
VERSION="$(cat "$ROOT/VERSION" | tr -d '[:space:]')"
if [ -z "$VERSION" ]; then
    echo "VERSION must contain a release version" >&2
    exit 1
fi

"$ROOT/scripts/package-app.sh"

STAGE="$(mktemp -d "$ROOT/build/dmg-stage.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT HUP INT TERM
ditto "$ROOT/build/Orcta Clean.app" "$STAGE/Orcta Clean.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create \
    -volname "Orcta Clean $VERSION" \
    -srcfolder "$STAGE" \
    -ov \
    -format UDZO \
    "$ROOT/build/Orcta-Clean-v$VERSION.dmg"

printf 'Created %s\n' "$ROOT/build/Orcta-Clean-v$VERSION.dmg"
