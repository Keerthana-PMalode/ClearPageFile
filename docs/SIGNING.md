# Signing Strategy

ClearPageFile signs the customer-facing MSI inside the build pipeline, after WiX produces it and before checksums and release packaging. The MSI is the only build signing target; builds do not recursively sign repository files.

## Development signing

Development signing uses a certificate with a private key in `Cert:\CurrentUser\My`. Before a local signed build, import the ignored development PFX once:

```powershell
$password = ConvertTo-SecureString 'test' -AsPlainText -Force
Import-PfxCertificate `
  -FilePath .\Build\Certificates\ClearPageFile-Development.pfx `
  -CertStoreLocation Cert:\CurrentUser\My `
  -Password $password
```

The configured development thumbprint in `build.json` selects the certificate. `signtool` signs with SHA-256 and an RFC 3161 timestamp, then verifies the MSI with the standard Authenticode policy.

## Production signing

Production signing is used when `build.json` requests Production mode or a restored production PFX is available. It requires a PFX path and password supplied at runtime; private keys and passwords are never committed.

The tagged GitHub release workflow is assigned to the protected `production` environment. It restores a base64 PFX from `SIGNING_CERTIFICATE` into the runner temporary directory and supplies `SIGNING_CERTIFICATE_PASSWORD` only to that job. The workflow must not expose these secrets to pull requests or fork builds.

The PFX is restored only for the tagged release job, is not logged, and is discarded with the ephemeral runner. Configure an RFC 3161 timestamp URL and, for production, the expected certificate thumbprint in `build.json` before enabling production releases.

## Payload scripts

PowerShell payloads are not `signtool` targets. If payload signing is required, sign only the explicit scripts in `Build/Payload` with `Set-AuthenticodeSignature` before WiX packages them.
