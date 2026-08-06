# ClearPageFile - Project Context

> **Purpose**
>
> This document serves as the engineering context for the ClearPageFile project.
> It provides the background, architecture, design decisions, engineering principles,
> build workflow, release strategy, and roadmap required to understand the project.
>
> This document is intended to be the primary context document for future
> development discussions and should evolve alongside the project.

---

## CTX-001 — Project Purpose

### Project Purpose

ClearPageFile is a lightweight Windows utility that automates the configuration required to clear the Windows page file during system shutdown.

The project is distributed as a Windows Installer (MSI) and is intentionally designed to be built using lightweight tooling without requiring Visual Studio.

### Technology Stack

| Component      | Technology              |
|----------------|-------------------------|
| Language       | PowerShell              |
| Installer      | WiX Toolset             |
| Build Tools    | .NET CLI                |
| Editor         | Visual Studio Code      |
| Signing        | Authenticode + SignTool |
| Source Control | Git / GitHub            |

Visual Studio is **not required**.

### Repository Structure

```
ClearPageFile/
│
├── Build/
│   ├── Payload/
│   └── Cert/
│
├── Installer/
│
├── scripts/
│
├── docs/
│
├── dist/
│
├── release/
│
├── logs/
│
├── build.json
│
├── README.md
│
└── .gitignore
```

---

## CTX-002 — Goals

### Engineering Goals

The primary engineering goals are:

- Lightweight development workflow
- IDE-independent build process
- Reproducible builds
- Maintainable architecture
- Transparent automation
- Professional release process
- Comprehensive documentation

### Build Philosophy

The build system should:

- be deterministic
- be reproducible
- require one command
- validate prerequisites
- produce verifiable artifacts
- fail fast
- provide useful diagnostics

The build should never depend on undocumented manual steps.

### Build Pipeline

```text
Validate Environment
        │
        ▼
Validate Certificate
        │
        ▼
Sign PowerShell Payloads
        │
        ▼
Build MSI (WiX)
        │
        ▼
Sign MSI
        │
        ▼
Verify Signatures
        │
        ▼
Generate Checksums
        │
        ▼
Publish Artifacts
```

### Build Architecture

The build orchestration is implemented using PowerShell.

```
Build.ps1
│
├── Test-Prerequisites
├── Test-Certificate
├── Sign-Payload
├── Build-MSI
├── Sign-MSI
├── Verify-Signatures
└── Publish-Artifacts
```

The build script should remain an orchestration layer.

Business logic belongs in reusable PowerShell modules.

### Configuration

Project configuration is centralized in:

```
build.json
```

Examples:

- Product name
- Version
- Output directories
- Certificate subject
- WiX project
- Minimum tool versions

The build should avoid hardcoded values.

---

## CTX-003 — Engineering Principles

### Engineering Principles

The project follows these principles:

- Simplicity over complexity.
- Reproducible builds.
- Documentation evolves with implementation.
- Automation replaces repetitive work.
- Security is part of the build.
- Repository is the source of truth.
- Fail fast.
- Explicit is better than implicit.

### Documentation Structure

```
docs/

PROJECT_CONTEXT.md
ARCHITECTURE.md
BUILD.md
SIGNING.md
RELEASE.md
CONTRIBUTING.md
ROADMAP.md
DECISIONS.md
ENGINEERING.md
```

Each document has a single responsibility.

### Architectural Decisions

Important design decisions are recorded in:

```
docs/DECISIONS.md
```

This document explains **why** decisions were made rather than only **what** was implemented.

### Engineering Manifest

ClearPageFile is designed around the belief that:

> The build system is as important as the application itself.

Every contributor should be able to:

- understand the project
- reproduce the build
- verify the artifacts
- contribute confidently

without relying on undocumented knowledge.

---

## CTX-004 — Repository Philosophy

### Repository Philosophy

The repository is the authoritative source for:

- documentation
- build process
- release process
- architecture
- engineering decisions

Historical conversations should not be required to understand the project.

### Build Outputs

Temporary build output:

```
dist/
```

Release artifacts:

```
release/
```

Generated installer files should not remain inside the Installer directory.

### Security

Development builds use a self-signed code-signing certificate.

Production releases should use a trusted code-signing certificate.

Private keys (.pfx) are never committed to source control.

Only public certificates (.cer) may be included when appropriate.

### Versioning

Version information should exist in one place only.

Everything else derives from that version.

Examples:

- MSI ProductVersion
- Release folder
- MSI filename
- Git tag
- Release notes

### Release Workflow

1. Validate prerequisites
2. Sign PowerShell scripts
3. Build MSI
4. Sign MSI
5. Verify signatures
6. Generate SHA-256 checksum
7. Generate build log
8. Publish release artifacts

### Release Quality Checklist

Environment

- Tool versions verified
- Clean workspace
- Configuration loaded

Security

- Certificate valid
- Payload signed
- MSI signed
- Signature verified

Build

- MSI generated
- Build log created
- Version validated

Release

- Checksums generated
- Release notes updated
- Artifacts published

### Source of Truth

The repository is the authoritative source for:

- documentation
- build process
- release process
- architecture
- engineering decisions

Historical conversations should not be required to understand the project.

---

## CTX-005 — Repository Scope

### Repository Scope

This repository contains:

- source code
- installer project
- build automation
- documentation
- release assets
- engineering decisions

Its purpose is to provide everything required to understand, build, verify, and release ClearPageFile without relying on external or undocumented knowledge.

### Long-Term Roadmap

#### Phase 1

Completed

- PowerShell payload
- WiX installer
- VS Code workflow
- Development signing
- Reproducible MSI build

#### Phase 2

Planned

- Build.ps1
- build.json
- Structured logging
- Exit codes
- Dist / Release folders

#### Phase 3

Planned

- Semantic versioning
- Release automation
- Checksums
- Build logs
- Documentation expansion

#### Phase 4

Future

- GitHub Actions
- Automated releases
- Timestamped production signing
- Installer testing
- Upgrade validation

### Using this document in future discussions

When starting a new engineering discussion, provide this document together with
any relevant architecture or build documents.

This allows the discussion to continue without relying on previous chat history
and keeps the repository as the authoritative source of project knowledge.
