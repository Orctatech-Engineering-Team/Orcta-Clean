# Contributing to Orcta Clean

Thanks for helping improve Orcta Clean. Contributions should preserve the project's core principles: transparency, local-only operation, and user-controlled cleanup.

## Before you start

- Search existing issues and pull requests to avoid duplicate work.
- For larger changes, open an issue first to discuss scope and safety implications.
- Keep changes focused and explain user-visible behavior and tradeoffs.
- For user-visible releases, update `VERSION` and add a dated entry to `CHANGELOG.md`. Use SemVer and a matching `v`-prefixed Git tag.

## Development setup

Requirements: macOS 15 or later and Xcode with Swift 6.

```sh
git clone https://github.com/Orctatech-Engineering-Team/Orcta-Clean.git
cd Orcta-Clean
swift build
swift run
```

Package a local app bundle with:

```sh
./scripts/package-app.sh
```

To package a drag-to-Applications DMG:

```sh
./scripts/package-dmg.sh
```

## Safety requirements

- Never delete or move files without a user action and clear confirmation.
- Prefer moving selected items to Trash over permanent deletion.
- Never automatically select developer, personal, credential, database, or application-support data.
- Treat unknown paths as review-required, not safe.
- Do not follow symbolic links into other locations or count their targets as duplicate data.
- Explain what a candidate is, why it exists, and the consequences of cleanup.
- Never send file paths, file contents, or scan results off the Mac.
- Keep command-line integrations narrowly scoped and avoid shell interpolation of scanned paths.

## Code and pull requests

- Follow the existing Swift naming and formatting style.
- Keep filesystem work off the main actor and support cancellation for long scans.
- Add or update tests when changing classification, size calculation, or cleanup behavior.
- Run `swift build` before opening a pull request. Include manual test steps if automated coverage is not practical.
- Describe permission changes and destructive behavior explicitly in the pull request.
- Do not include `.build`, packaged apps, DMGs, credentials, personal scan output, or unrelated generated files.

## Commit messages

Use a short imperative summary, for example:

```text
Add Xcode DerivedData scan details
```
