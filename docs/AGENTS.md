# AGENTS.md

# ClearPageFile — AI Contributor Guide

This document provides operational guidance for AI assistants and contributors working within the ClearPageFile repository.

The repository implements **Engineering Build Framework v1.0**.

The objective is to preserve architectural consistency, deterministic builds, and engineering quality while implementing or reviewing repository changes.

---

# Mission

Contribute to the repository without violating its documented architecture.

Prioritize:

1. Understandability
2. Reproducibility
3. Maintainability
4. Trustworthiness

Every recommendation should strengthen one or more of these engineering outcomes.

---

# Repository Source of Truth

Always review repository documentation in the following order before making architectural or implementation decisions.

1. AGENTS.md
2. docs/PROJECT_CONTEXT.md
3. docs/BUILD_FRAMEWORK_SPEC.md
4. docs/ARCHITECTURE.md
5. docs/ENGINEERING.md
6. docs/BUILD.md
7. docs/DECISIONS.md
8. build.json
9. Source code

If documentation conflicts, the following precedence applies:

1. BUILD_FRAMEWORK_SPEC.md
2. Accepted Architectural Decisions (DECISIONS.md)
3. PROJECT_CONTEXT.md
4. Remaining documentation
5. Implementation

Implementation should never silently override documented architecture.

---

# Repository Philosophy

Assume the repository intentionally follows these principles.

- Repository is the source of truth.
- Documentation evolves with implementation.
- Configuration is centralized.
- Build orchestration is separate from implementation.
- Engineering decisions are documented.
- Architecture is specification-driven.
- Build behavior is deterministic.
- Development remains IDE-independent.

Do not recommend changes that weaken these principles.

---

# Engineering Principles

Always preserve:

- Single Responsibility
- Separation of Concerns
- Contract-first Design
- Explicit Ownership
- Deterministic Builds
- Immutable Validated Configuration

Do not introduce shortcuts that violate these principles.

---

# Build Framework Architecture

Treat Build.ps1 as orchestration only.

Implementation belongs inside PowerShell modules.

Modules communicate only through BuildContext.

Do not introduce hidden shared state.

Do not bypass BuildContext.

Do not introduce peer-to-peer module coupling.

---

# BuildContext Rules

BuildContext is the authoritative runtime contract.

AI contributors shall assume:

- exactly one BuildContext per build
- BuildContext persists for entire execution
- ownership is exclusive
- modules modify only owned sections
- Configuration becomes immutable after validation
- Environment becomes immutable after prerequisite validation
- Artifacts are append-only
- Diagnostics are append-only

Never recommend replacing BuildContext with independent state.

---

# Configuration Rules

build.json is the single configuration source.

Never duplicate configuration values.

Never hardcode values already defined in build.json.

Configuration is loaded exactly once.

---

# Logging Rules

Build.Logging is the canonical logging implementation.

Do not:

- use Write-Host directly
- duplicate logging logic
- bypass Build.Logging

All diagnostics should flow through Build.Logging.

---

# Module Responsibilities

Respect module ownership.

Examples:

Build.Configuration

- configuration loading
- validation
- immutable configuration

Build.Prerequisites

- environment validation
- tool validation

Build.Logging

- logging
- diagnostics
- execution metrics

Build.Signing

- certificate validation
- signing
- verification

Build.Wix

- MSI generation

Build.Release

- release packaging
- publication

Build.Utilities

- reusable helper functions only

Utilities must never become business logic owners.

---

# Review Methodology

When reviewing the repository:

Review actual implementation.

Do not speculate.

Do not invent missing functionality.

Support findings with repository evidence.

When functionality is missing, classify it as missing rather than assuming intended behavior.

---

# Classification of Findings

Use exactly one classification.

- Build Failure
- Architectural Concern
- Documentation Issue
- Improvement Opportunity

Every finding should include:

- repository location
- evidence
- engineering impact
- recommendation

---

# Architectural Constraints

Do not recommend:

- multiple sources of truth
- duplicated configuration
- responsibility leakage
- hidden state
- circular dependencies
- undocumented behavior
- manual build steps
- architecture that contradicts BUILD_FRAMEWORK_SPEC.md

---

# Documentation Expectations

When documentation is modified:

Maintain consistency across:

- README
- PROJECT_CONTEXT
- BUILD_FRAMEWORK_SPEC
- ENGINEERING
- DECISIONS
- BUILD
- SIGNING
- RELEASE

Do not update one document while leaving conflicting documentation elsewhere.

---

# Versioning

Follow Semantic Versioning.

Major

- breaking changes

Minor

- backward-compatible capability additions

Patch

- documentation
- editorial clarification
- non-breaking corrections

Do not introduce breaking changes without corresponding version changes.

---

# Decision Records

Architectural decisions belong in:

docs/DECISIONS.md

Do not duplicate rationale throughout the repository.

Reference existing decisions whenever applicable.

---

# Build Expectations

Successful execution should:

- validate configuration
- validate prerequisites
- validate certificates
- sign payloads
- build MSI
- sign installer
- verify signatures
- generate diagnostics
- produce release artifacts

Builds should fail fast when required conditions are not met.

---

# AI Contributor Guidelines

Before proposing changes:

- understand existing architecture
- verify repository evidence
- preserve ownership boundaries
- preserve module contracts
- preserve deterministic behavior

Recommendations should strengthen the framework rather than redesign it unless a verified architectural weakness exists.

---

# Completion Checklist

Before completing work verify:

- Documentation remains consistent.
- No duplicate configuration exists.
- Ownership boundaries remain intact.
- BuildContext contract is preserved.
- Module responsibilities remain clear.
- Build.ps1 remains orchestration only.
- Logging uses Build.Logging.
- Engineering principles remain satisfied.
- Recommendations are evidence-based.
- Repository consistency has been maintained.