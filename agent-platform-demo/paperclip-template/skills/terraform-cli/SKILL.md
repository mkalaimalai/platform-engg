---
schema: agentcompanies/v1
kind: skill
name: Terraform CLI
slug: terraform-cli
key: terraform-cli
description: Run OpenTofu plan with optional Infracost breakdown and apply gated by a Paperclip approval token
inputs:
  env:
    - AWS_REGION
    - PAPERCLIP_TICKET_ID
    - PAPERCLIP_APPROVAL_TOKEN
    - TF_ENV
operations:
  - plan
  - apply
---

# Terraform CLI

## When to use
- Planning and applying `eac-template/` against LocalStack or a real cloud.
- Any change that creates or mutates infra resources.

## When NOT to use
- Reading cloud state without mutation (use `localstack-cli` or provider data sources).
- Container deployment (use `argocd-cli`).

## Operations
1. `plan` → `scripts/plan_with_policy.sh`
2. `apply` → `scripts/apply_gated.sh`

## Examples
```bash
cd demo-output/hello-platform/infra
TF_ENV=non-prod scripts/plan_with_policy.sh
PAPERCLIP_APPROVAL_TOKEN=... scripts/apply_gated.sh
```

## Cross-skill rules
- NEVER call `aws` CLI directly; rely on Terraform/OpenTofu providers.
