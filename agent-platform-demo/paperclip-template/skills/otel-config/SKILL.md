---
schema: agentcompanies/v1
kind: skill
name: OTel Collector Config
slug: otel-config
key: otel-config
description: Render an OpenTelemetry Collector YAML with prometheusremotewrite, loki, and awslogs exporters
inputs:
  env:
    - AWS_ENDPOINT_URL
    - LOG_GROUP_NAME
operations:
  - render_collector
---

# OTel Config

## When to use
- Generating `otel-collector.yaml` for a newly scaffolded service.

## When NOT to use
- Configuring the service source code's OTel SDK (out of scope).

## Operations
1. `render_collector` → `scripts/render_collector.sh`

## Examples
```bash
SERVICE_NAME=hello-platform LOG_GROUP_NAME=/local/hello-platform \
  scripts/render_collector.sh --service-name hello-platform
```

## Cross-skill rules
- Pure template renderer — never invokes cloud or cluster APIs.
