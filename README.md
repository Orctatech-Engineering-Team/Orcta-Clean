# Orcta Clean

**A transparent, review-first storage inspector for macOS.**

Orcta Clean helps users understand what is taking up disk space and review cleanup candidates before acting. It is a native SwiftUI application, and cleanup actions move selected items to the macOS Trash rather than permanently deleting them.

> **Project status:** early prototype. The app is not notarized, and the current developer cleanup flow does not yet detect running build tools. Review candidates carefully and keep backups of important data.

## Features

- Storage capacity, used space, and available space overview.
- Read-only scan of a folder selected by the user.
- Largest immediate child folders and files over 100 MB.
- Per-folder size and modification date for user application caches.
- Detection of Android emulator folders, Gradle caches/distributions, and Xcode DerivedData.
- Downloads analyzer for installers, archives, app bundles, and files over 100 MB.
- Explicit selection and confirmation before moving items to Trash.
- Local scan and cleanup history.

Orcta Clean does not request Full Disk Access, inspect application-support databases, remove SDK versions, manage Docker, or automatically select items for cleanup.

## Requirements

- macOS 15 or later
- Xcode with Swift 6

## Build and run

```sh
swift run
```

To package an ad-hoc-signed local `.app` bundle:

```sh
./scripts/package-app.sh
open "build/Orcta Clean.app"
```

This local package is not notarized or ready for public distribution. See [CONTRIBUTING.md](CONTRIBUTING.md) before submitting changes.

## Safety

- Scans are read-only.
- Cleanup candidates are not selected automatically.
- Cleanup requires explicit confirmation and moves items to Trash.
- Unknown data should be treated as important until its purpose is understood.
- Do not use Orcta Clean as a substitute for backups.

Report security issues privately; see [SECURITY.md](SECURITY.md).

## License

Orcta Clean is released under the [MIT License](LICENSE).
