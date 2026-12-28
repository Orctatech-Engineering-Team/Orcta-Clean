#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$ROOT"

VERSION="$(cat VERSION | tr -d '[:space:]')"
if [ -z "$VERSION" ]; then
    echo "VERSION must contain a release version" >&2
    exit 1
fi

swift build -c release
APP="$ROOT/build/Orcta Clean.app"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/OrctaClean "$APP/Contents/MacOS/OrctaClean"
cp Info.plist "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $VERSION" "$APP/Contents/Info.plist"
codesign --force --deep --sign - "$APP"
printf 'Created %s\n' "$APP"
