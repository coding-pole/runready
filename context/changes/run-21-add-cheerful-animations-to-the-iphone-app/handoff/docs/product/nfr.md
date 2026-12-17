---
doc: nfr
version: 1
status: accepted
accepted_revision: "sha256:1b556e5ba10a4140289791b51dc04f2c915d854b4d62a26b30dafecab3e32e24"
history:
  - { version: 1, date: 2026-12-13, change: "Migrated from the v1 PRD", by_change: "migration", adrs: [] }
---

# Non-functional requirements

## Requirements

### NFR-1 · Health data stays on the user's devices
Category: privacy
Target: Zero health records or credentials leave the user's devices without the user's explicit consent, and zero real health records or credentials exist in the public repository (verified by a repository scan before each release).
Scope: all

Migrated requirement: Health data does not leave the user's devices without the user's explicit consent; the public repository contains no real health data and no credentials.

### NFR-2 · Insufficient data is never shown as poor recovery
Category: availability
Target: In 100% of cases where the data is insufficient, the user sees a data-completeness message and no readiness assessment (verified by a test case with missing recovery data).
Scope: all

Migrated requirement: When data is insufficient, the user sees a data-completeness message instead of a readiness assessment; missing data is never presented as poor recovery.
