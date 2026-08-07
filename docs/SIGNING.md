# Signing Strategy

ClearPageFile supports both development signing and optional production signing while preserving the existing build flow.

## Development Signing

- Development builds use the existing local signing path.
- The signing module writes a signature marker beside the MSI when no production certificate is supplied.
- This remains the default behavior for local builds and CI unless production secrets are provided.

## Production Signing

- Production signing is enabled automatically when the build is configured for production mode or when the following GitHub secrets are present:
  - `CLEARPAGEFILE_PFX_PATH`
  - `CLEARPAGEFILE_PFX_PASSWORD`
  - `CLEARPAGEFILE_TIMESTAMP_URL` (optional)
  - `CLEARPAGEFILE_CERTIFICATE_PATH` (optional)
- The workflow fails safely if production signing is requested but the required secrets are unavailable.
- Production certificates are never committed to the repository.
- Password-protected PFX files are supported through the supplied secret.

## CI Guidance

- CI validates the signing behavior through the test script in `tests/Test-SigningSupport.ps1`.
- The build and release scripts continue to work with the existing development-signing behavior when production secrets are absent.
- Production signing can be enabled in GitHub Actions by configuring the required repository secrets.
