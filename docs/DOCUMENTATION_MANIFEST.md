# Documentation Manifest

## 1. Purpose

Defines repository documentation generation policy.

---

## 2. Canonical Documents

PROJECT_CONTEXT.md

BUILD_FRAMEWORK_SPEC.md

IMPLEMENTATION_GUIDE.md

---

## 3. Derived Documents

README.md

ARCHITECTURE.md

BUILD.md

DECISIONS.md

---

## 4. Projection Rules

...

---

## 5. Traceability

...

---

## 6. Regeneration Workflow

...

---

## 7. Validation Rules

...

---

## 8. governance:
  requirements:
    - governance/requirements/requirement-registry.yml
    - governance/requirements/requirements-traceability-matrix.yml
    - governance/requirements/requirement-namespace-summary.yml

  verification:
    - governance/verification/verification-method-catalogue.yml

  validation:
    - governance/validation/validate-requirements.ps1
    - governance/validation/validation-report.md