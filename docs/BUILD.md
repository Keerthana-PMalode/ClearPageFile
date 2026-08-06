# Build Documentation

## Build Pipeline

The ClearPageFile build pipeline is orchestrated by `scripts/Build.ps1`.
The pipeline executes in the following order:

1. Configuration loading
2. Prerequisites validation
3. Payload validation
4. WiX build
5. Signing
6. Metadata and checksum generation
7. Verification
8. Release packaging

The build also generates `build-info.json` and `SHA256SUMS.txt` as the build metadata and checksum manifest for release artifacts.

The build pipeline keeps source files in place and packages only generated artifacts.

## Artifact Layout

### dist/

The `dist/` folder contains build outputs only:

- `ClearPageFile.msi`
- `ClearPageFile.msi.sig`
- `build-info.json` (optional)
- `SHA256SUMS.txt` (optional)

Source files, payload scripts, installer source files, and development assets are not copied into `dist/`.

### release/

The `release/` folder contains distributable artifacts only:

- `ClearPageFile.msi`
- `ClearPageFile.msi.sig`
- `SHA256SUMS.txt` (optional)
- `RELEASE_NOTES.md` (optional)

### Build/Payload/

The payload scripts remain in:

- `Build/Payload/ClearPageFile-Tray.ps1`
- `Build/Payload/Update-ClearPageFile.ps1`
- `Build/Payload/Update-Junction.ps1`

They are packaged directly from source by the WiX installer.

## Build Behavior

- `scripts/Build.ps1` validates payload files but does not copy them into `dist/`.
- Only generated artifacts are copied into `release/`.
- Verification validates expected build artifacts instead of counting every file in `dist/`.

This layout preserves a clean separation between source and distribution artifacts.