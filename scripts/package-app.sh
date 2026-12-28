#!/bin/sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$ROOT"

swift build -c release
APP="$ROOT/build/Orcta Clean.app"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/OrctaClean "$APP/Contents/MacOS/OrctaClean"
cp Info.plist "$APP/Contents/Info.plist"
codesign --force --deep --sign - "$APP"
printf 'Created %s\n' "$APP"
