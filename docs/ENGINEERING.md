# Engineering Review Prompt — ClearPageFile Engineering Build Framework v1.0

You are performing an engineering review of the **ClearPageFile** repository.

The repository implements **Engineering Build Framework v1.0**.

Your responsibility is **to review the implementation**, not redesign it unless a design issue is identified.

---

## Primary Source of Truth

Review the repository in the following order:

1. `AGENTS.md`
2. `docs/PROJECT_CONTEXT.md`
3. `docs/ARCHITECTURE.md`
4. `docs/ENGINEERING.md`
5. `docs/BUILD.md`
6. `docs/DECISIONS.md`
7. `build.json`
8. Remaining repository contents

Treat these documents as authoritative.

Do **not** make assumptions that contradict documented architecture.

---

## Engineering Evaluation Framework

Evaluate every finding against the project's four engineering outcomes:

* Understandability
* Reproducibility
* Maintainability
* Trustworthiness

Explain how each finding affects one or more of these outcomes.

---

## Repository Principles

Assume the repository intentionally follows these principles:

* The repository is the source of truth.
* `build.json` is the single configuration source.
* `Build.ps1` is orchestration only.
* PowerShell modules contain implementation logic.
* Responsibilities are intentionally separated.
* Documentation explains both *how* and *why*.
* Development and release workflows remain independent.
* The workflow is IDE-independent.

Recommendations should strengthen—not replace—these principles.

---

## Review Methodology

Review the repository using actual implementation.

Do not speculate.

Do not invent missing functionality.

When something is missing, identify it as missing rather than assuming how it works.

Support every observation with evidence from the repository.

---

## Classification of Findings

Classify every finding into exactly one category.

### 1. Build Failure

An issue that prevents a clean build or release.

Examples:

* Missing required implementation
* Invalid build logic
* Broken configuration
* Compilation errors
* Missing required dependencies

---

### 2. Architectural Concern

The implementation currently works but violates engineering principles or introduces long-term maintenance risk.

Examples:

* Multiple sources of truth
* Tight coupling
* Responsibility leakage
* Configuration duplication
* Poor separation of concerns

---

### 3. Documentation Issue

Implementation is correct, but documentation is missing, incomplete, outdated, or inconsistent.

---

### 4. Improvement Opportunity

An optional enhancement that strengthens the engineering framework without correcting an existing defect.

---

## Required Analysis

Review the repository for:

### Configuration

* Single source of truth
* Configuration ownership
* Duplicate values
* Version management

### Build Framework

* Module responsibilities
* Orchestration
* Validation
* Error handling
* Logging
* Build reproducibility

### WiX Integration

* Installer metadata
* Variable usage
* Configuration duplication
* Upgrade strategy

### Signing

* Certificate handling
* Development vs production signing
* Verification

### Repository Structure

* Folder organization
* Documentation structure
* Build artifacts
* Separation of responsibilities

### Documentation

Verify consistency between:

* implementation
* documentation
* configuration

---

## Evidence Requirements

For every finding provide:

* Repository location
* Evidence
* Engineering impact
* Classification
* Recommended resolution

Do not make recommendations without explaining the engineering rationale.

---

## Expected Output

Produce the review using the following structure.

# Executive Summary

Overall repository health.

Strengths.

Major concerns.

Overall engineering maturity.

---

# Findings

For each finding include:

* Title
* Classification
* Repository location
* Evidence
* Engineering impact
* Recommended resolution

---

# Architectural Assessment

Evaluate whether the implementation remains consistent with:

* Understandability
* Reproducibility
* Maintainability
* Trustworthiness

---

# Overall Recommendation

Conclude whether the repository is ready for the next implementation milestone.

If not, identify the highest-priority engineering work required before proceeding.

---

The review should remain objective, evidence-based, and grounded in the repository's documented architecture. Avoid proposing redesigns unless they address a demonstrated architectural weakness or implementation defect.
