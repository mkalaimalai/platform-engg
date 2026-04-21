---
schema: agentcompanies/v1
kind: skill
name: Resilience4j Codemod
slug: resilience4j-codemod
key: resilience4j-codemod
description: Inject circuit-breaker, retry, and bulkhead patterns into a Spring Boot 3 microservice
inputs:
  env: []
operations:
  - inject_patterns
---

# Resilience4j Codemod

## When to use
- Adding baseline resilience patterns to a freshly-scaffolded Spring Boot service.

## When NOT to use
- Tuning config on already-annotated code (manual task).

## Operations
1. `inject_patterns` → `scripts/inject_patterns.sh`

## Examples
```bash
scripts/inject_patterns.sh --service-dir demo-output/hello-platform --patterns circuit-breaker,retry,bulkhead
```

## Cross-skill rules
- NEVER call `argocd`, `terraform`, `aws`, or `docker`.
