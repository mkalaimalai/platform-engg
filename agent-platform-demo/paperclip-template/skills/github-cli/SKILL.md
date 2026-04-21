---
schema: agentcompanies/v1
kind: skill
name: GitHub CLI
slug: github-cli
key: github-cli
description: Ensure a GitHub repository exists for a newly-scaffolded service
inputs:
  env:
    - GH_TOKEN
operations:
  - repo_ensure
---

# GitHub CLI

## When to use
- Creating (or verifying) the private repo the App Scaffolder pushes to.

## When NOT to use
- Managing PRs, issues, or actions — out of scope for this demo.

## Operations
1. `repo_ensure` → `scripts/repo_ensure.sh`

## Examples
```bash
GH_TOKEN=... scripts/repo_ensure.sh --owner acme --name hello-platform
```

## Cross-skill rules
- NEVER mutate cluster or infra state.
