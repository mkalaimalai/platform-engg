---
schema: agentcompanies/v1
kind: skill
name: Docker CLI
slug: docker-cli
key: docker-cli
description: Build a Docker image and push it to LocalStack ECR after authenticating via aws ecr get-login-password
inputs:
  env:
    - AWS_ENDPOINT_URL
    - AWS_DEFAULT_REGION
    - AWS_ACCESS_KEY_ID
    - AWS_SECRET_ACCESS_KEY
operations:
  - build_and_push
---

# Docker CLI

## When to use
- Building a service image from its `Dockerfile`.
- Pushing the built image to an ECR repo.

## When NOT to use
- Writing Kubernetes manifests (use `argocd-cli` skill owners).

## Operations
1. `build_and_push` → `scripts/build_and_push.sh`

## Examples
```bash
scripts/build_and_push.sh --context demo-output/hello-platform \
  --image 000000000000.dkr.ecr.us-east-1.localhost.localstack.cloud:4566/hello-platform \
  --tag v1
```

## Cross-skill rules
- NEVER mutate cluster or catalog state.
