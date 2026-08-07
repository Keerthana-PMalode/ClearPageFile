# Signing Strategy

ClearPageFile currently uses a development signing flow that is intended for local builds and validation.

## Current Approach

- Development builds use the certificate files referenced by `build.json` under the `signing` section.
- The current implementation writes a simulated signature marker beside the MSI as part of the build flow.
- Production signing is intentionally not implemented in this repository state.

## CI Guidance

- CI should validate the signing prerequisites without committing production certificates.
- Production signing can later be enabled through CI secrets and a separate signing configuration without changing the installer or release layout.
- The build and release scripts continue to work with the existing development-signing behavior until a production signing implementation is introduced.
