# Release Process

The release flow is driven by `scripts/Release.ps1` and uses `build.json` as the single source of truth for build configuration and versioning.

## Usage

Run the release flow with:

```powershell
./scripts/Release.ps1
```

To validate a requested version against `build.json` before packaging:

```powershell
./scripts/Release.ps1 -Version 1.0.0
```

If `-Version` is supplied, the script validates that it matches the version block in `build.json` and does not silently override configuration.

## Release Flow

1. Validate prerequisites.
2. Invoke `scripts/Build.ps1`.
3. Generate build metadata.
4. Generate checksums.
5. Verify artifacts.
6. Package release artifacts.
7. Emit a release summary.

## Artifact Structure

Release artifacts are packaged under a versioned folder such as `release/1.0.0/` and contain:

- `ClearPageFile.msi`
- `ClearPageFile.msi.sig`
- `build-info.json`
- `SHA256SUMS.txt`

## Verification

Release validation confirms:

- the MSI exists and is non-empty
- build metadata is valid JSON
- checksums are present when enabled in `build.json`
- signature markers are present when signature verification is enabled
- the release folder contains the expected packaged artifacts

## Build Modes

- Development builds use the local build scripts for validation and packaging.
- CI builds use [.github/workflows/build.yml](.github/workflows/build.yml) to validate the environment, build, release, verify, and upload release artifacts.
- Tagged releases use [.github/workflows/release.yml](.github/workflows/release.yml) when a Git tag matching `v*` is pushed.

## Tagged Release Publishing

When a tag such as `v1.2.3` is pushed:

1. The workflow extracts the version from the tag.
2. It validates that the tag version matches the version block in `build.json`.
3. It runs `scripts/Release.ps1` and `scripts/Verify.ps1`.
4. It publishes a GitHub Release containing:
   - `ClearPageFile-x.y.z.msi`
   - `SHA256SUMS.txt`
   - `build-info.json`

Release artifacts remain under `release/<version>/` and are not published with logs.

## Release Lifecycle

- Development builds validate locally and produce release artifacts under `release/<version>/`.
- CI builds run the same build and verification steps and upload artifacts for review.
- Tagged releases create a GitHub Release and publish the validated release assets.
- Production signing is optional and is enabled only when the required secrets are available.
