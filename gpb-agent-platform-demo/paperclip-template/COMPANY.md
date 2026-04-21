---
schema: agentcompanies/v1
kind: company
name: GPB Platform Demo
slug: gpb-platform-demo
description: Parallel multi-agent service onboarding for GPB — Backstage as visibility layer, Argo CD blue-green delivery, LocalStack AWS simulation, governance via Paperclip.
version: 0.1.0
authors:
  - name: Madhu Kalaimalai
    github: mkalaimalai
goals:
  - Onboard a microservice with conformance, observability, and resilience baked in
  - Produce a full audit trail of every agent action in Paperclip
agents:
  - ceo
  - app-scaffolder
  - eac-provisioner
  - argocd-deployer
  - observability-wirer
  - resilience-injector
  - backstage-registrar
  - conformance-auditor
skills:
  - backstage-cli
  - argocd-cli
  - terraform-cli
  - localstack-cli
  - docker-cli
  - otel-config
  - resilience4j-codemod
  - archunit-runner
  - github-cli
governance:
  approval_gates:
    - labels: [env:prod, op:apply]
      required_role: board
  budgets:
    global_circuit_breaker_pct: 150
---

# GPB Platform Demo

A portable `agentcompanies/v1` company that models an AI-native SDLC outer loop for
platform engineering. A single parent ticket fans out into six parallel workstreams —
source scaffolding, infrastructure provisioning, deployment, observability,
resilience, and catalog registration — all of which join at a single conformance
auditor.

```
                        ┌─────────┐
                        │   CEO   │
                        └────┬────┘
           ┌───────┬────────┼────────┬───────┬────────┐
           v       v        v        v       v        v
        app-    eac-    observ.-   resil.-  backst.- argocd-
        scaf-   prov.-  wirer      inject.- regist.- deployer
        folder  isioner                               
           └───────┴────────┼────────┴───────┴────────┘
                            v
                   ┌────────────────┐
                   │ conformance-   │  <-- join point
                   │   auditor      │
                   └────────────────┘
```
