---
schema: agentcompanies/v1
kind: skill
name: LocalStack CLI
slug: localstack-cli
key: localstack-cli
description: Ensure ECR repos and CloudWatch log groups exist in LocalStack, plus health checks
inputs:
  env:
    - AWS_ENDPOINT_URL
    - AWS_DEFAULT_REGION
    - AWS_ACCESS_KEY_ID
    - AWS_SECRET_ACCESS_KEY
operations:
  - ecr_ensure
  - logs_group_ensure
  - health_check
---

# LocalStack CLI

## When to use
- Creating an ECR repo for a service before image push.
- Creating a CloudWatch log group before OTel collector wiring.
- Verifying LocalStack's ECR + logs services are up before provisioning.

## When NOT to use
- Against real AWS — this skill exists specifically for LocalStack simulation.

## Operations
1. `ecr_ensure` → `scripts/ecr_ensure.sh`
2. `logs_group_ensure` → `scripts/logs_group_ensure.sh`
3. `health_check` → `scripts/health_check.sh`

## Examples
```bash
scripts/ecr_ensure.sh --repo hello-platform
scripts/logs_group_ensure.sh --group /local/hello-platform
scripts/health_check.sh
```

## Cross-skill rules
- Read-mostly; only `ecr_ensure` and `logs_group_ensure` mutate.
