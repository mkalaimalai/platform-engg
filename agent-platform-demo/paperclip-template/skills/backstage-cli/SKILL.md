---
schema: agentcompanies/v1
kind: skill
name: Backstage CLI
slug: backstage-cli
key: backstage-cli
description: Register catalog entities with Backstage and validate entity YAML via the official backstage-cli
inputs:
  env:
    - BACKSTAGE_URL
    - BACKSTAGE_TOKEN
operations:
  - register
  - validate
---

# Backstage CLI

## When to use
- Registering a freshly-rendered `catalog-info.yaml` location with Backstage.
- Validating an entity file before submitting it.

## When NOT to use
- Triggering deployments (use `argocd-cli`).
- Provisioning infra (use `terraform-cli`).

## Operations
1. `register` → `scripts/catalog_register.sh` — idempotent POST to `/api/catalog/locations`.
2. `validate` → `scripts/entity_validate.sh` — runs `npx backstage-cli config:check`.

## Examples
```bash
BACKSTAGE_URL=http://localhost:3000 BACKSTAGE_TOKEN=... \
  scripts/catalog_register.sh --target https://github.com/owner/repo/blob/main/catalog-info.yaml
scripts/entity_validate.sh --file catalog-info.yaml
```

## Cross-skill rules
- NEVER trigger Argo CD deployments.
- NEVER run Terraform.
