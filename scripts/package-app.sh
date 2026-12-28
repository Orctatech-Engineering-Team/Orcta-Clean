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
mkdir -p "$APP/Contents/Resources"
mkdir -p "$APP/Contents/Frameworks"
cp .build/release/OrctaClean "$APP/Contents/MacOS/OrctaClean"
cp Assets/Brand/OrctaClean.icns "$APP/Contents/Resources/OrctaClean.icns"
SPARKLE_FRAMEWORK="$ROOT/.build/artifacts/sparkle/Sparkle/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework"
if [ ! -d "$SPARKLE_FRAMEWORK" ]; then
    echo "Sparkle.framework not found at $SPARKLE_FRAMEWORK" >&2
    exit 1
fi
ditto "$SPARKLE_FRAMEWORK" "$APP/Contents/Frameworks/Sparkle.framework"
cp Info.plist "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $VERSION" "$APP/Contents/Info.plist"
/usr/bin/install_name_tool -add_rpath "@loader_path/../Frameworks" "$APP/Contents/MacOS/OrctaClean"
if ! /usr/bin/otool -l "$APP/Contents/MacOS/OrctaClean" | grep -Fq '@loader_path/../Frameworks'; then
    echo "Sparkle framework runtime path was not embedded correctly." >&2
    exit 1
fi
codesign --force --deep --sign - "$APP"
printf 'Created %s\n' "$APP"
