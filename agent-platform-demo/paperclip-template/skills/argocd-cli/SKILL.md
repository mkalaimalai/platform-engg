---
schema: agentcompanies/v1
kind: skill
name: Argo CD CLI
slug: argocd-cli
key: argocd-cli
description: Create Argo CD Applications, query blue-green Rollout status, and ensure AnalysisTemplates exist
inputs:
  env:
    - ARGOCD_URL
    - ARGOCD_USERNAME
    - ARGOCD_PASSWORD
operations:
  - app_create
  - rollout_status
  - analysis_template_ensure
---

# Argo CD CLI

## When to use
- Registering a new service as an Argo CD Application.
- Polling a blue-green Rollout for readiness.
- Ensuring a Prometheus-backed AnalysisTemplate exists before a Rollout runs.

## When NOT to use
- Provisioning cluster infra (use `terraform-cli`).
- Pushing images (use `docker-cli`).

## Operations
1. `app_create` → `scripts/app_create.sh`
2. `rollout_status` → `scripts/rollout_status.sh`
3. `analysis_template_ensure` → `scripts/analysis_template_ensure.sh`

## Examples
```bash
scripts/app_create.sh --name hello-platform --repo https://github.com/owner/hello-platform \
  --path demo-output/hello-platform/k8s --dest-namespace platform-demo
scripts/rollout_status.sh --name hello-platform --namespace platform-demo --timeout 600
scripts/analysis_template_ensure.sh --namespace platform-demo
```

## Cross-skill rules
- NEVER run Terraform.
- NEVER push images to the registry.
