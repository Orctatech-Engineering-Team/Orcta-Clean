# OrctaClean

Native SwiftUI macOS storage inspector and cautious cache cleanup prototype.

## Build and run

Requires Xcode and Swift 6:

```sh
cd ~/Desktop/OrctaClean
swift run
```

To package a local `.app` bundle:

```sh
./scripts/package-app.sh
open build/OrctaClean.app
```

The resulting app is ad-hoc signed for local testing. It is not notarized or ready for public distribution.

## Current prototype scope

- Shows volume capacity, used space, and available space.
- Scans a folder selected by the user; the scan is read-only.
- Reports the largest immediate child folders and files at least 100 MB.
- Measures per-app folders under the current user's `~/Library/Caches`, including size and folder modification date.
- Detects Android AVD folders, Gradle caches/distributions, and Xcode DerivedData.
- Analyzes top-level Downloads installers, archives, app bundles, and files at least 100 MB.
- Lets the user explicitly select candidates and move them to Trash after a confirmation.
- Persists local scan and cleanup history in the app's UserDefaults.

This prototype does not scan protected system locations, inspect app-support databases, remove SDK versions, manage Docker, or request Full Disk Access. It does not yet detect running developer tools before cleanup.
