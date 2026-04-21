# Agent Platform Demo

An AI-native SDLC outer loop: Paperclip agents powered by Claude Code skills autonomously
scaffold, provision, deploy, observe, harden, and register a microservice end-to-end.
Backstage is kept strictly as the visibility layer; its Scaffolder is intentionally bypassed.

## Quick start

```bash
make bootstrap                 # one-time: start LocalStack, k3d, Argo CD, Paperclip; import template
make demo NAME=hello-platform       # issue the single intent — agents do the rest
make teardown                  # remove everything
```

## What runs locally

- **LocalStack** (port 4566) simulates ECR + CloudWatch Logs — zero AWS cost
- **k3d** single-node Kubernetes cluster (`platform-demo`)
- **Argo CD + Argo Rollouts** inside k3d — blue-green delivery
- **Paperclip** (`pnpm dev` on port 3100) — agent orchestration
- **Backstage** (port 3000) — unified visibility portal
- **Prometheus + Grafana** — metrics for Argo Rollouts analysis

## CLI prerequisites

`docker`, `aws`, `kubectl`, `k3d`, `argocd`, `tofu`, `gh`, `mvn`, `jq`, `yq`,
`xmlstarlet`, `envsubst`, `npx`, `pnpm`, `shellcheck`.

## Layout

See `IMPLEMENTATION_PLAN_v2.md` (one level up) for the full architecture.

- `paperclip-template/` — portable `agentcompanies/v1` company (agents + skills)
- `microservice-template/` — Spring Boot 3 / Java 21 skeleton
- `eac-template/` — OpenTofu for LocalStack ECR + CloudWatch + k3d namespace
- `argo-template/` — Argo CD Application + Argo Rollouts blue-green manifests
- `backstage-plugin-agent-activity/` — custom Backstage tab showing agent tickets
- `adapters/` — glue scripts between Paperclip and Claude Code
- `tests/` — e2e and smoke tests
