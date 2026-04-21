---
schema: agentcompanies/v1
kind: skill
name: ArchUnit Runner
slug: archunit-runner
key: archunit-runner
description: Run architecture conformance tests on a Spring Boot service; seeds a default test suite if none exists
inputs:
  env: []
operations:
  - run_tests
---

# ArchUnit Runner

## When to use
- Conformance-auditor phase: confirm controllers, services, and repository layering is respected.

## When NOT to use
- Unit-testing business logic (out of scope).

## Operations
1. `run_tests` → `scripts/run_archunit.sh`

## Examples
```bash
scripts/run_archunit.sh --service-dir demo-output/hello-platform
```

## Cross-skill rules
- Read-only against source; never mutates runtime state.
