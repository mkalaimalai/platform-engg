# GPB Platform Demo (Paperclip company)

A spec-compliant `agentcompanies/v1` company that drives a full platform engineering
outer loop with 8 agents and 9 skills. Import it into any Paperclip instance with
one CLI call — no UI clicks.

## Overview

Backstage is kept strictly as the visibility layer; its Scaffolder is bypassed. The
CEO agent is the single fan-out point: it creates six parallel worker tickets and one
conformance-auditor ticket that depends on all six. The auditor is the only join.

## Org chart

```
CEO
├── App Scaffolder       (copies microservice-template, pushes to GitHub)
├── EaC Provisioner      (OpenTofu against LocalStack + k3d)
├── Argo CD Deployer     (renders argo-template/ + blue-green Rollout)
├── Observability Wirer  (OTel collector config)
├── Resilience Injector  (resilience4j codemod)
├── Backstage Registrar  (writes + registers catalog-info.yaml)
└── Conformance Auditor  (JOIN: 4 independent checks)
```

## Agents

| Slug | Role | Skills | Budget/mo |
|---|---|---|---|
| `ceo` | Orchestrator; creates 7 child tickets | — | $50 |
| `app-scaffolder` | Scaffolds the service and pushes to GitHub | `github-cli` | $30 |
| `eac-provisioner` | Provisions ECR, logs group, k8s namespace | `terraform-cli`, `localstack-cli` | $30 |
| `argocd-deployer` | Creates Argo CD Application + blue-green Rollout | `argocd-cli`, `localstack-cli` | $30 |
| `observability-wirer` | Renders OTel collector YAML | `otel-config`, `localstack-cli` | $30 |
| `resilience-injector` | Adds circuit-breaker / retry / bulkhead | `resilience4j-codemod` | $30 |
| `backstage-registrar` | Writes and registers `catalog-info.yaml` | `backstage-cli` | $30 |
| `conformance-auditor` | Join point; runs 4 checks | `archunit-runner`, `argocd-cli`, `backstage-cli`, `localstack-cli` | $40 |

## Skills

| Slug | What it does |
|---|---|
| `backstage-cli` | Register and validate catalog entities |
| `argocd-cli` | App create + Rollout status + AnalysisTemplate ensure |
| `terraform-cli` | OpenTofu plan + gated apply |
| `localstack-cli` | ECR / logs ensure + health check |
| `docker-cli` | Build and push to LocalStack ECR |
| `otel-config` | Render OTel collector YAML |
| `resilience4j-codemod` | Inject resilience patterns into Spring Boot |
| `archunit-runner` | Architecture conformance tests |
| `github-cli` | Ensure a private repo exists |

## Getting started

```bash
# Validate the template (no writes)
pnpm paperclipai company import ./paperclip-template --dryRun

# Import as a new company
pnpm paperclipai company import ./paperclip-template --target new --yes

# Or from a git reference once published
pnpm paperclipai company import <org>/gpb-agent-templates/gpb-platform-demo --target new --yes

# Import into an existing company (replace collisions)
pnpm paperclipai company import ./paperclip-template \
  --target existing --companyId <company-id> --collision replace

# Selective: only CEO + Conformance Auditor
pnpm paperclipai company import ./paperclip-template \
  --agents ceo,conformance-auditor --target new
```

> Run these from the directory where Paperclip CLI is installed (`~/github-repos/ai-tools/paperclip`),
> or invoke via `pnpm --prefix ~/github-repos/ai-tools/paperclip paperclipai company import ...`.

## Prerequisites

- `paperclipai >= 2026.325.0`
- Docker Desktop with ≥ 4 GB RAM
- AWS credentials (dummy `test`/`test` for LocalStack is fine)
- GitHub token (`GH_TOKEN`) for App Scaffolder

## Configuration

Environment variables consumed by the skills:

- `PAPERCLIP_URL`, `BACKSTAGE_URL`, `BACKSTAGE_TOKEN`
- `ARGOCD_URL`, `ARGOCD_USERNAME`, `ARGOCD_PASSWORD`
- `AWS_ENDPOINT_URL`, `AWS_DEFAULT_REGION`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`
- `GH_TOKEN`, `GITHUB_OWNER`
- `TF_ENV`, `PAPERCLIP_APPROVAL_TOKEN` (for gated prod apply)

## Links

- Agent Companies spec: <https://github.com/paperclipai/companies>
- Paperclip: <https://github.com/paperclipai/paperclip>
