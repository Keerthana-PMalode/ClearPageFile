# IMPLEMENTATION_GUIDE.md

# ClearPageFile — Implementation Guide

> **Purpose**
>
> This document defines the repository-wide implementation policy for the ClearPageFile Engineering Build Framework.
>
> It establishes the process by which documented architecture is translated into implementation while preserving engineering consistency, specification conformance, and repository maintainability.
>
> This guide governs **how implementation work is planned, executed, validated, documented, and reviewed**.
>
> It complements, but does not replace, the engineering specification contained in `BUILD_FRAMEWORK_SPEC.md`.

---

# 1. Implementation Philosophy

ClearPageFile follows a **Specification-First** engineering methodology.

Architecture is defined before implementation.

Implementation exists to realize the documented architecture rather than evolve it.

Engineering decisions are documented before they are implemented whenever practical.

Implementation shall remain traceable to documented requirements throughout the project lifecycle.

---

# 2. Repository Authority

Implementation shall follow the repository documentation in the following order of authority:

1. AGENTS.md
2. BUILD_FRAMEWORK_SPEC.md
3. PROJECT_CONTEXT.md
4. ARCHITECTURE.md
5. ENGINEERING.md
6. DECISIONS.md
7. BUILD.md
8. build.json
9. Source Code

Implementation shall not contradict documentation with higher authority.

Where conflicts exist, implementation shall be brought into conformance with the authoritative documentation unless an approved architectural decision supersedes it.

---

# 3. Authoritative Implementation Contract

`BUILD_FRAMEWORK_SPEC.md` is the authoritative implementation contract for the Engineering Build Framework.

It defines:

* architecture
* BuildContext
* lifecycle
* module responsibilities
* ownership
* contracts
* governance
* conformance requirements
* architectural invariants

Implementation shall conform to this specification.

Implementation shall not redefine architectural contracts independently.

---

# 4. Specification-First Development

Implementation work shall proceed in the following sequence:

```text
Requirements
↓
Architecture
↓
Specification
↓
Implementation
↓
Validation
↓
Documentation Synchronization
↓
Review
↓
Approval
```

Implementation shall never precede documented architecture.

---

# 5. Incremental Delivery

The Engineering Build Framework shall be implemented incrementally.

Each implementation phase shall produce a repository that remains internally consistent and reviewable.

Large-scale implementation spanning multiple architectural components in a single phase should be avoided unless explicitly approved.

---

# 6. Module Dependency Order

Modules shall be implemented according to architectural dependency.

Recommended implementation order:

1. Build.Utilities
2. Build.Logging
3. Build.Configuration
4. Build.Prerequisites
5. Build.Signing
6. Build.Wix
7. Build.Release

Additional modules shall follow the same dependency-driven approach.

---

# 7. Module Implementation Policy

Before implementation begins:

* Review the applicable specification.
* Identify module responsibilities.
* Identify ownership boundaries.
* Identify BuildContext interactions.
* Identify documented invariants.
* Identify public interfaces.

Implementation shall remain within the documented module scope.

Responsibilities assigned to other modules shall not be implemented.

---

# 8. BuildContext Conformance

BuildContext is the authoritative runtime contract.

All implementation shall preserve:

* documented lifecycle
* ownership
* mutation rules
* state transitions
* initialization order
* consumer responsibilities

Implementation shall not introduce undocumented state or alternative runtime models.

---

# 9. BuildContext Lifecycle Alignment

Implementation shall align with the documented lifecycle.

Typical execution sequence:

```text
Build.ps1
↓
Create BuildContext
↓
Load Configuration
↓
Validate Configuration
↓
Initialize Logging
↓
Validate Prerequisites
↓
Validate Certificates
↓
Sign Payload
↓
Build MSI
↓
Sign Installer
↓
Verify Artifacts
↓
Publish Release
↓
Complete BuildContext
```

Modules shall execute only within their documented lifecycle stage.

---

# 10. Build.ps1 Responsibilities

Build.ps1 shall remain an orchestration layer.

Its responsibilities are limited to:

* BuildContext creation
* pipeline orchestration
* module invocation
* error propagation
* exit code management

Business logic shall reside in PowerShell modules.

---

# 11. Module Completion Criteria

A module shall be considered complete only when:

* documented responsibilities are implemented
* public interfaces conform to specification
* BuildContext interactions conform
* ownership rules are preserved
* error handling is implemented
* diagnostics are generated
* logging follows Build.Logging
* validation passes
* documentation is updated

Partial implementation shall be identified explicitly.

---

# 12. Phase Validation Gates

No implementation phase shall begin until the previous phase satisfies all validation criteria.

Validation shall confirm:

* specification conformance
* architectural consistency
* module contract compliance
* BuildContext compliance
* successful testing
* documentation synchronization
* review completion

Failure of any validation gate shall block subsequent implementation.

---

# 13. Conformance Verification

Every completed implementation phase shall undergo a conformance review.

Verification shall include:

* contract coverage
* ownership verification
* lifecycle compliance
* BuildContext usage
* architectural invariants
* dependency compliance
* logging integration
* error handling

Implementation shall be validated against documented behaviour rather than inferred expectations.

---

# 14. Implementation Gaps and Defects

Implementation status shall be classified accurately.

## Implementation Gap

Behaviour documented but not yet implemented.

Expected during phased delivery.

Not a defect.

## Build Failure

Implemented functionality does not execute correctly.

## Architectural Concern

Implementation violates documented architecture.

## Documentation Issue

Repository documentation no longer reflects implementation.

## Improvement Opportunity

Optional enhancement that strengthens the engineering framework without correcting an existing defect.

Planned functionality shall not be reported as a build failure solely because implementation has not yet begun.

---

# 15. Documentation Synchronization

Documentation is part of the implementation.

Every completed implementation milestone shall review:

* README.md
* PROJECT_CONTEXT.md
* ARCHITECTURE.md
* BUILD.md
* BUILD_FRAMEWORK_SPEC.md
* DECISIONS.md
* ENGINEERING.md
* AGENTS.md

Documentation shall remain consistent with implementation.

Changes requiring architectural rationale shall be recorded in DECISIONS.md.

Normative architectural changes shall be reflected in BUILD_FRAMEWORK_SPEC.md.

---

# 16. Validation and Testing

Implementation shall include appropriate validation.

Validation may include:

* configuration validation
* module contract validation
* prerequisite validation
* certificate validation
* build verification
* signature verification
* artifact verification
* release verification

Validation shall fail fast whenever required conditions are not satisfied.

---

# 17. Traceability

Implementation shall remain traceable.

Each implemented capability should be traceable to:

* specification section
* documented requirement
* module responsibility
* architectural decision

Traceability shall support future maintenance and engineering review.

---

# 18. Governance

Implementation shall preserve repository governance.

Engineering changes affecting:

* architecture
* contracts
* BuildContext
* lifecycle
* ownership
* module interfaces

shall undergo architectural review before implementation.

Where appropriate, governance changes shall be documented through an Architectural Decision Record (ADR).

---

# 19. AI-Assisted Development

AI-assisted development tools are implementation collaborators.

They shall assist with:

* specification interpretation
* contract implementation
* conformance review
* validation
* documentation updates
* engineering analysis

AI tools shall not redefine documented architecture without explicit architectural review.

---

# 20. AI Implementation Workflow

When implementing repository changes using AI:

1. Review AGENTS.md.
2. Review BUILD_FRAMEWORK_SPEC.md.
3. Identify the implementation phase.
4. Extract the applicable module contract.
5. Implement only the current module.
6. Validate implementation.
7. Review conformance.
8. Update documentation.
9. Complete the validation gate.
10. Proceed to the next phase only after successful completion.

---

# 21. AI Review Expectations

AI reviews shall be evidence-based.

Reviews shall:

* distinguish implementation gaps from defects
* respect documented implementation phases
* avoid speculative redesign
* preserve architectural contracts
* verify documented responsibilities
* recommend documentation updates where required

Recommendations shall strengthen the documented architecture rather than replace it.

---

# 22. Definition of Done

An implementation phase is complete only when:

* implementation conforms to BUILD_FRAMEWORK_SPEC.md
* module responsibilities are satisfied
* BuildContext contract is preserved
* validation passes
* documentation is synchronized
* engineering review is complete
* governance requirements are satisfied
* repository consistency is maintained

Only after meeting these conditions may subsequent implementation phases begin.

---

# 23. Engineering Objective

The objective of this implementation policy is to ensure that ClearPageFile evolves through disciplined, specification-driven engineering.

Every implementation milestone shall improve:

* Understandability
* Reproducibility
* Maintainability
* Trustworthiness

Implementation is considered successful only when repository behaviour, architecture, documentation, and engineering intent remain aligned.
