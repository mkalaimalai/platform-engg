# AI-Native SDLC: Automating the Platform Engineering Outer Loop
## Implementation Plan for Claude Code

> **Audience:** Claude Code. Read top to bottom and execute.
>
> **Time budget:** ~4–6 hours of Claude Code work end to end on a single repo.

---

## Vision

Traditional platform engineering relies on developers triggering **Backstage Software Templates** manually — fill out a form, a scaffolder runs, pipelines kick off. The human is the glue between every step.

This plan replaces that model with an **AI-Native SDLC outer loop**: AI agents powered by Claude Code skills autonomously drive every platform engineering concern — scaffolding the app, provisioning infra, building and pushing images, deploying blue-green, wiring observability, injecting resilience patterns, and running conformance checks. The developer issues one intent (`make demo NAME=hello-gpb`) and the agents handle the rest.

**Backstage is intentionally kept — but only as the visibility layer.** Its plugin ecosystem gives a unified portal for ArgoCD status, Kubernetes health, GitHub repo info, and agent activity without building those integrations from scratch. The Backstage Scaffolder is **bypassed entirely**: the CEO agent replaces it as the orchestration trigger. AI skills write the `catalog-info.yaml` and register it; no human fills out a Backstage form.

### SDLC phase → agent mapping

| SDLC Phase | Agent | What replaces manual work |
|---|---|---|
| **Create app** | App Scaffolder | Renders microservice from template, pushes to GitHub |
| **Provision infra** | EaC Provisioner | Runs Terraform against LocalStack (ECR, CloudWatch, k8s namespace) |
| **Build & push** | App Scaffolder + docker-cli skill | Multi-stage Docker build, ECR push |
| **Deploy** | Argo CD Deployer | Blue-green Rollout via Argo CD + Argo Rollouts |
| **Monitor** | Observability Wirer | Generates OTel collector config wired to Prometheus + Loki + CloudWatch |
| **Maintain** | Resilience Injector + Conformance Auditor | Injects circuit-breaker/retry patterns; validates compliance post-deploy |
| **Catalog** | Backstage Registrar | Writes and registers `catalog-info.yaml` — no Backstage Scaffolder used |

---

## 0. Read this first (constraints + ground rules)

- **MCP is disabled.** Every integration is a bash or Python script wrapped inside a Skill. Do not propose MCP servers.
- **Backstage is the visibility layer only.** It holds the catalog, renders ArgoCD/k8s/GitHub plugin data, and shows the Agent Activity tab. It does NOT execute any scaffolding — the Backstage Scaffolder is intentionally bypassed. AI skills create catalog entries; Backstage just displays them.
- **Parallel-by-default.** The CEO agent fans out to all worker agents simultaneously via Paperclip tickets. Conformance Auditor is the only join point.
- **Portable template.** The Paperclip company definition lives in `paperclip-template/` and conforms to `agentcompanies/v1`. It can be imported into any Paperclip instance (local, prod, or a teammate's laptop) with one `pnpm paperclipai company import` command.
- **No secrets in the template.** Only env-var references. Secrets come from `.env` at import time; the spec's export flow scrubs them automatically.
- **Zero cloud cost.** All AWS services are simulated locally by **LocalStack** (port 4566). No real AWS account needed. `AWS_ENDPOINT_URL=http://localhost:4566` redirects all AWS API calls.
- **No Harness.** CD and blue-green delivery handled by **Argo CD + Argo Rollouts** running inside a local **k3d** Kubernetes cluster. `harness-pipeline-author` agent is replaced by `argocd-deployer` agent.
- **One repo.** Everything in `gpb-agent-platform-demo/`.
- **Determinism over cleverness.** Skill scripts must be idempotent.
- **Local Paperclip instance.** This demo runs against the local Paperclip installation at `~/github-repos/ai-tools/paperclip` started via `pnpm dev` on port 3100. No Docker image required for Paperclip itself. The `bootstrap` target manages starting that process.

---

## 1. Final deliverable — what "done" looks like

A developer issues a single intent. AI agents handle every platform engineering step autonomously:

```bash
make bootstrap          # one-time: starts paperclip + backstage, imports template
make demo NAME=hello-gpb
```

Then within ~10 minutes — **no Backstage form, no manual pipeline trigger, no infrastructure click-ops**:

1. Paperclip CEO agent receives the goal, fans out **6 parallel tickets** (replacing the Backstage Scaffolder trigger).
2. The 6 worker agents execute concurrently across the full outer loop: app creation, infra provisioning, deployment, observability, resilience, catalog registration.
3. Conformance Auditor waits for all 6 to close, runs validation, posts verdict.
4. LocalStack has ECR repo + CloudWatch log group; k3d has VPC namespace + deployment.
5. Argo CD application exists with blue-green Rollout strategy via Argo Rollouts.
6. Service registered in Backstage catalog (written by AI, not a human form); "Agent Activity" tab shows full ticket history via the Backstage plugin.
7. `curl http://localhost:8080/health` returns `200 OK` (routed through k3d ingress).

`make teardown` removes everything cleanly.

---

## 2. Repo layout (Claude Code: create exactly this)

```
gpb-agent-platform-demo/
├── README.md
├── Makefile                              # bootstrap, demo, teardown
├── docker-compose.yml                    # localstack + registry + prometheus + grafana + backstage
├── .env.example
├── .gitignore
│
├── paperclip-template/                   # ← portable, spec-compliant company
│   ├── COMPANY.md                        # agentcompanies/v1 frontmatter
│   ├── README.md
│   ├── LICENSE
│   ├── agents/
│   │   ├── ceo/AGENTS.md
│   │   ├── app-scaffolder/AGENTS.md
│   │   ├── eac-provisioner/AGENTS.md
│   │   ├── argocd-deployer/AGENTS.md          # replaces harness-pipeline-author
│   │   ├── observability-wirer/AGENTS.md
│   │   ├── resilience-injector/AGENTS.md
│   │   ├── backstage-registrar/AGENTS.md
│   │   └── conformance-auditor/AGENTS.md
│   └── skills/
│       ├── backstage-cli/
│       │   ├── SKILL.md
│       │   └── scripts/{catalog_register.py, entity_validate.py}
│       ├── argocd-cli/
│       │   ├── SKILL.md
│       │   └── scripts/{app_create.py, rollout_status.py, analysis_template_ensure.py}
│       ├── terraform-cli/
│       │   ├── SKILL.md
│       │   └── scripts/{plan_with_policy.sh, apply_gated.sh}
│       ├── docker-cli/
│       │   ├── SKILL.md
│       │   └── scripts/build_and_push.sh
│       ├── otel-config/
│       │   ├── SKILL.md
│       │   └── scripts/render_collector.py
│       ├── resilience4j-codemod/
│       │   ├── SKILL.md
│       │   └── scripts/inject_patterns.py
│       ├── archunit-runner/
│       │   ├── SKILL.md
│       │   └── scripts/run_archunit.sh
│       ├── localstack-cli/
│       │   ├── SKILL.md
│       │   └── scripts/{ecr_ensure.sh, logs_group_ensure.sh, health_check.sh}
│       └── github-cli/
│           ├── SKILL.md
│           └── scripts/repo_ensure.sh
│
├── microservice-template/                # the skeleton App Scaffolder copies
│   ├── pom.xml                           # Spring Boot 3, Java 21
│   ├── Dockerfile
│   ├── src/main/java/com/gpb/hello/
│   │   ├── HelloApplication.java
│   │   └── HealthController.java
│   ├── src/main/resources/application.yml
│   └── catalog-info.yaml.template
│
├── eac-template/                         # the skeleton EaC Provisioner copies
│   ├── main.tf                           # LocalStack ECR, CloudWatch log group, k8s namespace
│   ├── variables.tf
│   ├── outputs.tf
│   └── versions.tf
│
├── argo-template/
│   ├── rollout.yaml.tmpl                  # Argo Rollouts blue-green Rollout resource
│   ├── service.yaml.tmpl                  # stable + preview Services
│   ├── analysis-template.yaml             # AnalysisTemplate querying Prometheus
│   └── application.yaml.tmpl             # Argo CD Application manifest
│
├── backstage-plugin-agent-activity/      # custom Backstage UI tab
│   ├── package.json
│   ├── src/api/PaperclipApi.ts
│   └── src/components/AgentActivityCard.tsx
│
├── adapters/
│   ├── ceo_fanout.sh                     # `make demo` calls this — creates parent ticket via curl+jq
│   ├── paperclip_to_claude_code.sh       # heartbeat → claude code session
│   └── ticket_join.sh                    # Conformance Auditor waits on siblings via curl+jq
│
├── demo-output/                          # generated by `make demo` — gitignored
│   └── <service-name>/
│
└── tests/
    ├── e2e/test_full_demo.sh
    └── smoke/test_health_endpoint.sh
```

**Note:** Paperclip's `claude_local` adapter handles `~/.claude/skills/` symlinking at runtime based on each agent's declared skill access — no top-level `claude-agents/` or `shared-skills/` directories needed.

---

## 3. Build sequence — phase by phase

### Phase 0 — Repo skeleton (10 min)

**Goal:** Empty repo with the directory tree from section 2, `.gitignore`, `README.md` stub, `Makefile` with placeholder targets, `docker-compose.yml`, `.env.example`, and the `paperclip-template/` scaffolding files.

**Prompt for Claude Code:**
> Create the directory structure listed in section 2. Initialize a git repo. Add a `.gitignore` excluding `demo-output/`, `.env`, `*.tfstate*`, `node_modules/`, `target/`, `.terraform/`. Write a `README.md` explaining the project and telling the user to run `make bootstrap` then `make demo NAME=hello-gpb`.
>
> Write a `Makefile` with targets `bootstrap`, `demo`, `teardown`, `clean`, `template-check` — bodies can be `@echo "TODO"` for now.
>
> Write `docker-compose.yml` with these services — **do NOT include Paperclip; it runs via `pnpm dev` separately**:
> - `localstack` — image `localstack/localstack:3`, ports `4566:4566`, env `SERVICES=ecr,ecs,elbv2,ec2,logs,iam`, `DEFAULT_REGION=us-east-1`, volume `localstack-data:/var/lib/localstack`
> - `registry` — image `registry:2`, ports `5001:5000` (local Docker image registry), volume `registry-data:/var/lib/registry`
> - `prometheus` — image `prom/prometheus:v2.51.0`, ports `9090:9090`, config mounted from `observability/prometheus.yml`
> - `grafana` — image `grafana/grafana:10.4.0`, ports `3030:3000`, env `GF_AUTH_ANONYMOUS_ENABLED=true`
> - `backstage` — image `backstage/backstage:latest` (placeholder), ports `3000:7007`
>
> Write `.env.example` with all required variables:
> ```
> PAPERCLIP_URL=http://localhost:3100
> AWS_ENDPOINT_URL=http://localhost:4566
> AWS_ACCESS_KEY_ID=test
> AWS_SECRET_ACCESS_KEY=test
> AWS_DEFAULT_REGION=us-east-1
> LOCAL_REGISTRY=localhost:5001
> ARGOCD_URL=https://localhost:8080
> ARGOCD_USERNAME=admin
> ARGOCD_PASSWORD=
> BACKSTAGE_URL=http://localhost:3000
> BACKSTAGE_TOKEN=
> GH_TOKEN=
> GITHUB_OWNER=
> K3D_CLUSTER_NAME=gpb-demo
> ```
>
> Inside `paperclip-template/`, create empty `COMPANY.md`, `README.md`, and an `MIT` `LICENSE` file, plus empty `agents/<slug>/` and `skills/<slug>/` subdirectories matching the section 2 tree.

**Acceptance:** `tree -L 4 paperclip-template/` matches the layout. `docker compose config` validates without errors. Paperclip image tag pins to a known version (not `:latest`).

---

### Phase 1 — The 9 skills (parallelizable, ~60 min)

Skills now live at `paperclip-template/skills/<slug>/`. Each `SKILL.md` follows this spec-compliant shape:

```markdown
---
schema: agentcompanies/v1
kind: skill
name: <display name>
slug: <kebab-case-slug>
key: <same-as-slug>
description: <one sentence — when to use>
inputs:
  env:
    - VAR_ONE
    - VAR_TWO
operations:
  - op_name_1
  - op_name_2
---

# <Display Name>

## When to use
<2–3 bullets>

## When NOT to use
<2–3 bullets>

## Operations
<numbered list mapping each to a script in scripts/>

## Examples
<bash invocations>

## Cross-skill rules
<which skills this one must NEVER invoke>
```

Within Phase 1, the 9 skills are independent — spawn parallel sub-tasks.

**CLI-first rule:** All skill scripts are shell scripts (`*.sh`) that invoke CLI tools directly — `argocd`, `kubectl`, `aws`, `gh`, `docker`, `tofu`, `backstage-cli`, `mvn`. No Python wrappers for CLI calls. Python is only permitted where no CLI exists and structured data manipulation is unavoidable (see 1.6, 1.7). Every script must accept `--help`, be idempotent, and emit structured JSON to stdout via `jq -n`.

#### 1.1 — `paperclip-template/skills/backstage-cli/`

**Prompt:**
> Create `SKILL.md` (spec-compliant frontmatter, slug `backstage-cli`, env inputs `BACKSTAGE_URL` and `BACKSTAGE_TOKEN`, operations `register` and `validate`) plus two shell scripts.
> `scripts/catalog_register.sh` — uses `curl` to POST `{"target": "<catalog-info-yaml-url>"}` to `${BACKSTAGE_URL}/api/catalog/locations` with `Authorization: Bearer ${BACKSTAGE_TOKEN}`. Idempotent: first `curl` GET existing locations and skip if already registered. Emits `{"ts":...,"skill":"backstage-cli","op":"register","target":...,"result":...}` via `jq -n`.
> `scripts/entity_validate.sh` — runs `backstage-cli config:check --config <entity-file>` (the official `@backstage/cli` npm tool, invoked via `npx backstage-cli`). Exits 0 on valid, 1 on error. Emits JSON result.
> Cross-skill rule: never trigger Argo CD deployments; never run Terraform.

#### 1.2 — `paperclip-template/skills/argocd-cli/`

**Prompt:**
> Create `SKILL.md` (spec frontmatter, slug `argocd-cli`, env inputs `ARGOCD_URL`, `ARGOCD_USERNAME`, `ARGOCD_PASSWORD`, operations `app_create`, `rollout_status`, `analysis_template_ensure`) plus 3 shell scripts. All scripts log in via `argocd login ${ARGOCD_URL} --username ${ARGOCD_USERNAME} --password ${ARGOCD_PASSWORD} --insecure` at the top (idempotent).
> `scripts/app_create.sh` — idempotent: `argocd app get "$NAME" 2>/dev/null` to check existence; creates via `argocd app create` with `--repo`, `--path`, `--dest-namespace` flags if missing. Emits app name + sync status as JSON via `argocd app get "$NAME" -o json | jq`.
> `scripts/rollout_status.sh` — polls `kubectl argo rollouts get rollout "$NAME" -n "$NS" -o json` every 10s up to `$TIMEOUT` seconds. Emits `{"phase":"...","ready":true|false}` when terminal or on timeout.
> `scripts/analysis_template_ensure.sh` — `kubectl apply -f argo-template/analysis-template.yaml -n "$NS"`; verifies with `kubectl get analysistemplate success-rate -n "$NS"`. Idempotent.
> Cross-skill rule: never run Terraform; never push images to registry.

#### 1.3 — `paperclip-template/skills/terraform-cli/`

**Prompt:**
> Create `SKILL.md` (spec frontmatter, slug `terraform-cli`, env inputs `AWS_REGION`, `PAPERCLIP_TICKET_ID`, `PAPERCLIP_APPROVAL_TOKEN`, operations `plan`, `apply`). All scripts invoke `tofu` (OpenTofu CLI).
> `scripts/plan_with_policy.sh` — runs `tofu init -input=false && tofu plan -out=tf.plan -input=false`. If `infracost` is on PATH, runs `infracost breakdown --path tf.plan --format json` and appends cost summary. Emits JSON summary via `jq -n`.
> `scripts/apply_gated.sh` — reads `$PAPERCLIP_TICKET_ID` and `$PAPERCLIP_APPROVAL_TOKEN`. If `$TF_ENV=prod` and `$PAPERCLIP_APPROVAL_TOKEN` is unset, prints error JSON and exits 1. Otherwise runs `tofu apply -auto-approve tf.plan`. Emits apply result JSON.
> Cross-skill rule: never call `aws` CLI directly; use Terraform/OpenTofu data sources.

#### 1.4 — `paperclip-template/skills/localstack-cli/`

**Prompt:**
> Create `SKILL.md` (spec frontmatter, slug `localstack-cli`, env inputs `AWS_ENDPOINT_URL` default `http://localhost:4566`, `AWS_DEFAULT_REGION` default `us-east-1`, `AWS_ACCESS_KEY_ID` default `test`, `AWS_SECRET_ACCESS_KEY` default `test`, operations `ecr_ensure`, `logs_group_ensure`, `health_check`).
> All scripts pass `--endpoint-url "$AWS_ENDPOINT_URL"` to every `aws` CLI call.
> `scripts/ecr_ensure.sh` — `aws ecr describe-repositories --repository-names "$REPO_NAME"` to check; `aws ecr create-repository --repository-name "$REPO_NAME"` if missing. Emits `{"repo_uri":"..."}` via `jq`.
> `scripts/logs_group_ensure.sh` — `aws logs describe-log-groups --log-group-name-prefix "$GROUP_NAME"` to check; `aws logs create-log-group --log-group-name "$GROUP_NAME"` if missing. Emits `{"log_group":"..."}`.
> `scripts/health_check.sh` — `curl -sf "${AWS_ENDPOINT_URL}/_localstack/health"`, pipes to `jq` to assert `.services.ecr == "running" and .services.logs == "running"`. Exits 0 or 1.
> Cross-skill rule: read-mostly; only `ecr_ensure` and `logs_group_ensure` mutate.

#### 1.5 — `paperclip-template/skills/docker-cli/`

**Prompt:**
> Create `SKILL.md` (spec frontmatter, slug `docker-cli`, operations `build_and_push`) plus `scripts/build_and_push.sh` accepting `--context <dir>`, `--image <name>`, `--tag <tag>`. Steps: (1) `aws ecr get-login-password --region "$AWS_DEFAULT_REGION" --endpoint-url "$AWS_ENDPOINT_URL" | docker login --username AWS --password-stdin "$ECR_HOST"`; (2) `docker build -t "$IMAGE:$TAG" "$CONTEXT"`; (3) `docker push "$IMAGE:$TAG"` and `docker push "$IMAGE:latest"`. Emits `{"image_uri":"..."}` via `jq -n`.

#### 1.6 — `paperclip-template/skills/otel-config/`

**Prompt:**
> Create `SKILL.md` (spec frontmatter, slug `otel-config`, operations `render_collector`) plus `scripts/render_collector.sh` accepting `--service-name`, optional `--loki-url` (default `http://localhost:3100`), optional `--prometheus-url` (default `http://localhost:9090`). Uses `envsubst` to render an OTel Collector YAML template (`skills/otel-config/templates/collector.yaml.tmpl`) substituting `$SERVICE_NAME`, `$LOKI_URL`, `$PROMETHEUS_URL`, `$AWS_ENDPOINT_URL`, `$LOG_GROUP_NAME`. The template includes `prometheusremotewrite`, `loki`, and `awslogs` exporters. Output goes to `demo-output/$SERVICE_NAME/observability/otel-collector.yaml`. Emits `{"output_path":"..."}` via `jq -n`.
> Also create `skills/otel-config/templates/collector.yaml.tmpl` — the full OTel Collector YAML template with the three exporters and variable placeholders.
> **Note:** `envsubst` is the only substitution tool needed — no Python required.

#### 1.7 — `paperclip-template/skills/resilience4j-codemod/`

**Prompt:**
> Create `SKILL.md` (spec frontmatter, slug `resilience4j-codemod`, operations `inject_patterns`) plus `scripts/inject_patterns.sh` accepting `--service-dir <dir>` and `--patterns circuit-breaker,retry,bulkhead`. This script orchestrates three sub-steps, each a focused tool call:
> (a) **pom.xml** — use `mvn versions:use-dep-version` or direct `xmlstarlet ed` to add `io.github.resilience4j:resilience4j-spring-boot3` under `<dependencies>` if not present. Use `xmlstarlet` (XML CLI), not Python.
> (b) **application.yml** — use `yq eval` to merge resilience4j config blocks into `application.yml`. Idempotent: check key existence before writing.
> (c) **controllers** — use `grep -rl '@RestController'` to find controller files; use `sed` to prepend `@CircuitBreaker(name="default")` import + annotation if not present.
> Finish with `mvn -f "$SERVICE_DIR" compile -q` to verify. Emits `{"injected":["circuit-breaker","retry","bulkhead"],"compile":"ok"}`.
> Cross-skill rule: never call `argocd`, `terraform`, `aws`, or `docker`.

#### 1.8 — `paperclip-template/skills/archunit-runner/`

**Prompt:**
> Create `SKILL.md` (spec frontmatter, slug `archunit-runner`, operations `run_tests`) plus `scripts/run_archunit.sh` accepting `--service-dir <dir>`. If `src/test/java` has no `*ArchitectureTest.java`, write a default one asserting: (a) controllers depend only on services, (b) no field injection (`@Autowired` on fields), (c) all controllers have `@RestController`, (d) packages follow `com.gpb.<service>.{controller,service,repository}`. Run via `mvn -f "$SERVICE_DIR" test -Dtest=ArchitectureTest -q`. Parse Maven output: capture FAILED/ERROR lines and emit `{"passed":true|false,"violations":[...]}` via `jq -n --argjson`.

#### 1.9 — `paperclip-template/skills/github-cli/`

**Prompt:**
> Create `SKILL.md` (spec frontmatter, slug `github-cli`, env input `GH_TOKEN`, operations `repo_ensure`) plus `scripts/repo_ensure.sh` accepting `--name <repo>` and `--owner <owner>`. Uses `gh repo view "$OWNER/$NAME"` to check existence; `gh repo create "$OWNER/$NAME" --private --confirm` if missing. All `gh` commands authenticate via `GH_TOKEN` env var (no login step needed). Emits `{"clone_url":"...","ssh_url":"..."}` by parsing `gh repo view "$OWNER/$NAME" --json url,sshUrl | jq`.

**Acceptance for Phase 1:** All 9 skills exist, each with spec-compliant `SKILL.md` frontmatter. Every script is a `.sh` file — no `.py` files in `skills/`. `bash -n` passes on every script. `shellcheck` passes on every script. Each script prints usage when called with `--help`. YAML frontmatter parses cleanly under `yq eval` on every `SKILL.md`.

**CLI prerequisites** (document in README, checked by `make bootstrap`): `aws`, `argocd`, `kubectl`, `tofu`, `docker`, `gh`, `mvn`, `jq`, `yq`, `xmlstarlet`, `envsubst`, `npx` (for `backstage-cli`). No `requirements.txt` needed — all skills are CLI-only.

---

### Phase 2 — The 8 agents (parallelizable, ~45 min)

Agents live at `paperclip-template/agents/<slug>/AGENTS.md`. Each follows this spec-compliant shape:

```markdown
---
schema: agentcompanies/v1
kind: agent
name: <Display Name>
slug: <kebab-case-slug>
adapter: claude_local
model: claude-opus-4-7
reports_to: <parent-slug-or-null>
heartbeat: event | scheduled:<cadence>
budget_monthly_usd: <number>
skills:
  - <skill-slug-1>
  - <skill-slug-2>
forbidden_skills:
  - <skill-slug-x>
can_create_tickets_for:
  - <agent-slug>
---

# <Display Name>

## Mission (one sentence)
<...>

## Inputs you will receive
- Paperclip ticket with: <fields>

## Skills you may use
<list — must match frontmatter>

## Skills you must NEVER invoke
<list — must match frontmatter>

## Tickets you may create
- To: <agent>  Type: <type>  When: <condition>

## Definition of done
- [ ] <criterion 1>
- [ ] <criterion 2>
- [ ] Posted structured JSON verdict comment to parent ticket
- [ ] Closed your ticket with status "complete"

## Escalation rules
- If <X>, set ticket status to "blocked" with a comment addressed to @ceo.

## Output contract
Every comment you post MUST be valid JSON matching:
{"agent": "...", "ticket_id": "...", "status": "...", "artifacts": [...], "verdict": "..."}
```

Within Phase 2, all 8 agents are independent — parallelize.

#### 2.1 — `paperclip-template/agents/ceo/AGENTS.md`

**Prompt:**
> Write the CEO agent AGENTS.md. Spec frontmatter: `kind: agent`, slug `ceo`, adapter `claude_local`, model `claude-opus-4-7`, `reports_to: null`, `heartbeat: event`, `budget_monthly_usd: 50`, skills list empty (CEO delegates only), `can_create_tickets_for` lists all 7 worker slugs. Mission: on receiving a parent "Onboard service <name>" ticket, create 6 parallel child tickets (app-scaffolder, eac-provisioner, observability-wirer, resilience-injector, backstage-registrar, argocd-deployer) with label `parallel:true`, then create 1 ticket for conformance-auditor with `depends_on` pointing to all 6 child ticket IDs. **The CEO is the fan-out point — `ceo_fanout.py` only creates the parent ticket.** Never invokes skills directly. Definition of done: all 7 child tickets created, parent marked "in-progress" until auditor closes.

#### 2.2 — `paperclip-template/agents/app-scaffolder/AGENTS.md`

**Prompt:**
> Write the App Scaffolder AGENTS.md. Spec frontmatter: slug `app-scaffolder`, adapter `claude_local`, reports_to `ceo`, `heartbeat: event`, budget `$30`, skills: `[github-cli]`, forbidden_skills: `[argocd-cli, terraform-cli, localstack-cli]`. Mission: copy `microservice-template/` to `demo-output/<service-name>/`, render templated values, push to GitHub via github-cli skill. Definition of done: `mvn compile` succeeds on the rendered source; repo pushed; parent ticket comment includes clone URL.

#### 2.3 — `paperclip-template/agents/eac-provisioner/AGENTS.md`

**Prompt:**
> Write the EaC Provisioner AGENTS.md. Spec frontmatter: `kind: agent`, slug `eac-provisioner`, reports_to `ceo`, budget `$30`, skills: `[terraform-cli, localstack-cli]`, forbidden_skills: `[argocd-cli, resilience4j-codemod, github-cli]`. Mission: (1) run `localstack_cli.health_check` to confirm LocalStack is ready; (2) run `localstack_cli.ecr_ensure` and `localstack_cli.logs_group_ensure`; (3) copy `eac-template/` to `demo-output/<service-name>/infra/`, set `TF_VAR_localstack_endpoint=$AWS_ENDPOINT_URL`; (4) run `plan_with_policy.sh` then `apply_gated.sh` (env=non-prod bypasses approval). Definition of done: Terraform state shows ECR repo + k8s namespace + Rollout resource; outputs JSON posted to parent ticket with ECR URI and k8s namespace name.

#### 2.4 — `paperclip-template/agents/argocd-deployer/AGENTS.md`

**Prompt:**
> Write the Argo CD Deployer AGENTS.md. Spec frontmatter: `kind: agent`, slug `argocd-deployer`, reports_to `ceo`, budget `$30`, skills: `[argocd-cli, localstack-cli]`, forbidden_skills: `[terraform-cli, github-cli, docker-cli, resilience4j-codemod]`. Mission: after EaC Provisioner posts outputs (ECR URI + k8s namespace) to the parent ticket, render `argo-template/rollout.yaml.tmpl`, `service.yaml.tmpl`, and `application.yaml.tmpl` substituting service name and image URI. Apply manifests via `kubectl apply`, then call `argocd_cli.app_create` and `analysis_template_ensure`. Wait pattern: poll parent ticket for EaC outputs comment every 30s, max 15 min. Definition of done: `argocd app get <name>` returns Healthy + Synced; Rollout phase is `Healthy`; comment posted to parent with Argo CD app URL.

#### 2.5 — `paperclip-template/agents/observability-wirer/AGENTS.md`

**Prompt:**
> Write the Observability Wirer AGENTS.md. Spec frontmatter: slug `observability-wirer`, reports_to `ceo`, budget `$30`, skills: `[otel-config, localstack-cli]`, forbidden_skills: `[terraform-cli, argocd-cli, resilience4j-codemod]`. Mission: generate `otel-collector.yaml` in `demo-output/<service-name>/observability/` using the otel-config skill with Prometheus + Loki exporters and the LocalStack CloudWatch log group name from EaC Provisioner's output. May run in parallel with App Scaffolder — no dependency on EaC outputs for the initial render; log group name can be templated and replaced at apply time. May run in parallel with App Scaffolder — no dependency on EaC outputs.

#### 2.6 — `paperclip-template/agents/resilience-injector/AGENTS.md`

**Prompt:**
> Write the Resilience Injector AGENTS.md. Spec frontmatter: slug `resilience-injector`, reports_to `ceo`, budget `$30`, skills: `[resilience4j-codemod]`, forbidden_skills: `[argocd-cli, terraform-cli, localstack-cli, docker-cli]`. Mission: after App Scaffolder posts "source tree ready" comment, run resilience4j-codemod with `circuit-breaker,retry,bulkhead`. Wait pattern: poll App Scaffolder's ticket for "complete" status, max 5 min. Definition of done: pom.xml has resilience4j dependency; application.yml has resilience4j block; at least one controller annotated; `mvn compile` still passes.

#### 2.7 — `paperclip-template/agents/backstage-registrar/AGENTS.md`

**Prompt:**
> Write the Backstage Registrar AGENTS.md. Spec frontmatter: slug `backstage-registrar`, reports_to `ceo`, budget `$30`, skills: `[backstage-cli]`, forbidden_skills: everything else. Mission: render `catalog-info.yaml` from template using `envsubst` (substituting repo URL from App Scaffolder's ticket comment), call `catalog_register.sh`. Wait pattern: poll App Scaffolder for repo URL. Definition of done: `GET ${BACKSTAGE_URL}/api/catalog/entities` includes the new component.

#### 2.8 — `paperclip-template/agents/conformance-auditor/AGENTS.md`

**Prompt:**
> Write the Conformance Auditor AGENTS.md — the JOIN POINT. Spec frontmatter: `kind: agent`, slug `conformance-auditor`, reports_to `ceo`, budget `$40`, skills: `[archunit-runner, localstack-cli, backstage-cli, argocd-cli]` (all read-only modes), `heartbeat: event`, `depends_on: [app-scaffolder-ticket, eac-provisioner-ticket, argocd-deployer-ticket, observability-wirer-ticket, resilience-injector-ticket, backstage-registrar-ticket]`. Mission: use `adapters/ticket_join.sh` to wait for all 6 siblings to close, then run 4 checks: (a) archunit-runner on service dir, (b) HTTP GET `http://localhost:8080/health` (retry 30×10s — routed through k3d ingress), (c) catalog entity exists in Backstage, (d) `argocd_cli.rollout_status` returns `ready: true`. Post single JSON verdict to CEO ticket with all 4 results. On failure, status = "complete-with-issues" not "failed" — failures are reportable, not fatal.

**Acceptance for Phase 2:** All 8 AGENTS.md files exist, each enumerates `skills` and `forbidden_skills` explicitly and *consistently* (what's in `skills` is not in `forbidden_skills`). Each has a definition-of-done checklist. `yq eval` parses all 8 frontmatters.

---

### Phase 3 — Paperclip template metadata (~20 min)

This phase creates the three spec-required top-level files that make `paperclip-template/` importable.

#### 3.1 — `paperclip-template/COMPANY.md`

**Prompt:**
> Write `paperclip-template/COMPANY.md` with YAML frontmatter: `schema: agentcompanies/v1`, `name: GPB Platform Demo`, `slug: gpb-platform-demo`, `description: Parallel multi-agent service onboarding for GPB — Backstage trigger, Argo CD blue-green delivery, LocalStack AWS simulation, governance via Paperclip`, `version: 0.1.0`, `authors: [{name: Madhu Kalaimalai, github: mkalaimalai}]`, `goals:` (two items: onboarding with baked-in conformance+observability+resilience; full audit trail). List all 8 agent slugs under `agents:` (`ceo`, `app-scaffolder`, `eac-provisioner`, `argocd-deployer`, `observability-wirer`, `resilience-injector`, `backstage-registrar`, `conformance-auditor`) and all 9 skill slugs under `skills:` (`backstage-cli`, `argocd-cli`, `terraform-cli`, `localstack-cli`, `docker-cli`, `otel-config`, `resilience4j-codemod`, `archunit-runner`, `github-cli`). Add a `governance:` block with: `approval_gates: [{labels: [env:prod, op:apply], required_role: board}]` and `budgets: {global_circuit_breaker_pct: 150}`. Body: one paragraph explaining the parallel fan-out org chart plus an ASCII diagram.

#### 3.2 — `paperclip-template/README.md`

**Prompt:**
> Write `paperclip-template/README.md` with these sections: overview (2 paragraphs), org chart (ASCII), agent table (slug / role / skills / budget), skill table (slug / description), getting-started (the import command — see 3.4), prerequisites (`paperclipai >= 2026.325.0`, Docker, AWS creds, Harness API key), configuration (list of env vars the skills consume), and links to the Agent Companies spec at `github.com/paperclipai/companies` and the Paperclip repo at `github.com/paperclipai/paperclip`.

#### 3.3 — `paperclip-template/LICENSE`

**Prompt:**
> Write an MIT LICENSE file with copyright holder "GPB Platform Engineering" and current year 2026.

#### 3.4 — Import command documentation in the template README

Include this canonical block in `paperclip-template/README.md`:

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

> **Note:** Run the above from the directory where Paperclip CLI is installed (`~/github-repos/ai-tools/paperclip`), or invoke via `pnpm --prefix ~/github-repos/ai-tools/paperclip paperclipai company import ...`.

#### 3.5 — `adapters/ceo_fanout.sh`

**Prompt:**
> Write `adapters/ceo_fanout.sh` — the script `make demo` calls. Accepts `--name <service-name>` and `--company-id <id>`. Uses `curl` to POST to `${PAPERCLIP_URL}/api/companies/<company-id>/issues` creating **one parent ticket only**, assigned to agent `ceo`, title "Onboard service <name>". Body constructed via `jq -n --arg name "$NAME"`. Supports `--dry-run` flag: prints the JSON body it would POST without sending. On success, prints the Paperclip dashboard URL via `jq -r .url`. Uses `set -euo pipefail`.

#### 3.6 — `adapters/paperclip_to_claude_code.sh`

**Prompt:**
> Write `adapters/paperclip_to_claude_code.sh` — invoked by Paperclip's claude_local adapter on ticket dispatch. Reads ticket JSON from stdin; extracts `agent_slug` and `body` via `jq -r`. Runs `claude --print --dangerously-skip-permissions "<body>"` from the demo repo root, capturing stdout to a temp file. POSTs the output back to Paperclip as a ticket comment via `curl`. Closes the ticket via a PATCH request setting `status: complete`. Tees all output to `demo-output/audit/<ticket_id>.log` for audit. Uses `set -euo pipefail`.

#### 3.7 — `adapters/ticket_join.sh`

**Prompt:**
> Write `adapters/ticket_join.sh` — used by Conformance Auditor. Accepts `--company-id <id>` and `--ticket-ids <id1,id2,...>`. Polls `${PAPERCLIP_URL}/api/companies/<id>/issues/<ticket-id>` via `curl` for each sibling every 15s. Uses `jq` to check `.status` against terminal states (`complete`, `complete-with-issues`, `cancelled`, `blocked`). Exits when all siblings reach a terminal state or after 30 min timeout. Emits `{"<ticket_id>":"<final_status>",...}` as final JSON output via `jq -n`. Uses `set -euo pipefail`.

**Acceptance for Phase 3:** `pnpm --prefix ~/github-repos/ai-tools/paperclip paperclipai company import ./paperclip-template --dryRun` prints a valid import preview showing 8 agents + 9 skills + company metadata with no errors. `bash adapters/ceo_fanout.sh --name test --company-id test --dry-run` prints the JSON body without POSTing.

---

### Phase 4 — The microservice + EaC + Argo templates (~40 min)

#### 4.1 — `microservice-template/` (Spring Boot 3 / Java 21)

**Prompt:**
> Create a minimal Spring Boot 3 / Java 21 microservice in `microservice-template/`. Files:
> - `pom.xml` — Spring Boot 3.x parent, `spring-boot-starter-web`, `spring-boot-starter-actuator`, `micrometer-registry-prometheus`. Java 21 compiler target.
> - `src/main/java/com/gpb/hello/HelloApplication.java` — standard `@SpringBootApplication` main class.
> - `src/main/java/com/gpb/hello/HealthController.java` — `@RestController` with `GET /health` returning `{"status":"ok"}` and HTTP 200.
> - `src/main/resources/application.yml` — expose actuator endpoints (`health`, `prometheus`), server port 8080.
> - `Dockerfile` — multi-stage: `maven:3.9-eclipse-temurin-21` build stage, `eclipse-temurin:21-jre-alpine` runtime. Expose 8080.
> - `catalog-info.yaml.template` — Backstage Component descriptor with `{{SERVICE_NAME}}`, `{{GITHUB_REPO_URL}}` placeholders. Kind: Component, type: service, lifecycle: experimental.

**Acceptance:** `mvn -f microservice-template compile` outputs `BUILD SUCCESS`. `docker build microservice-template` succeeds.

#### 4.2 — `eac-template/` (OpenTofu: LocalStack ECR + CloudWatch + k3d namespace)

**Prompt:**
> Create OpenTofu config in `eac-template/` targeting LocalStack and the local k3d cluster:
> - `versions.tf` — require `opentofu >= 1.7`, providers `hashicorp/aws ~> 5.0` and `hashicorp/kubernetes ~> 2.30`.
> - `variables.tf` — `service_name` (string), `localstack_endpoint` (default `http://localhost:4566`), `image_uri` (string), `k8s_namespace` (default `gpb-demo`).
> - `providers.tf` — configure AWS provider with `endpoints { ecr = var.localstack_endpoint, cloudwatchlogs = var.localstack_endpoint }`, `access_key = "test"`, `secret_key = "test"`, `skip_credentials_validation = true`, `skip_metadata_api_check = true`, `skip_requesting_account_id = true`. Configure Kubernetes provider using the k3d kubeconfig (`~/.kube/config`, context `k3d-${var.k8s_namespace}`).
> - `main.tf` — `aws_ecr_repository` for the service; `aws_cloudwatch_log_group` `/local/<service_name>`; `kubernetes_namespace` for the service.
> - `outputs.tf` — `ecr_repository_uri`, `log_group_name`, `k8s_namespace`.

**Acceptance:** `tofu -chdir=eac-template validate` outputs `Success!`. `tofu -chdir=eac-template plan -var service_name=test -var image_uri=localhost:5001/test:latest` exits 0 (LocalStack must be running).

#### 4.3 — `argo-template/` (Argo CD Application + Argo Rollouts Blue-Green)

**Prompt:**
> Create four files in `argo-template/`:
>
> `rollout.yaml.tmpl` — Argo Rollouts `Rollout` resource. Variables `{{SERVICE_NAME}}`, `{{IMAGE_URI}}`, `{{NAMESPACE}}`. Spec: `replicas: 2`, strategy `blueGreen` with `autoPromotionEnabled: false`, `activeService: {{SERVICE_NAME}}-active`, `previewService: {{SERVICE_NAME}}-preview`, `analysis.templates: [{templateName: success-rate}]`.
>
> `service.yaml.tmpl` — two `Service` resources: `{{SERVICE_NAME}}-active` (stable, port 8080) and `{{SERVICE_NAME}}-preview` (port 8080). Both select `app: {{SERVICE_NAME}}`.
>
> `analysis-template.yaml` — `AnalysisTemplate` named `success-rate`. Queries Prometheus at `http://prometheus:9090` for `sum(rate(http_server_requests_seconds_count{status!~"5..",service="{{SERVICE_NAME}}"}[2m])) / sum(rate(http_server_requests_seconds_count{service="{{SERVICE_NAME}}"}[2m]))`. Success condition: `result >= 0.95`. Interval 30s, count 3.
>
> `application.yaml.tmpl` — Argo CD `Application` resource. Variables `{{SERVICE_NAME}}`, `{{NAMESPACE}}`, `{{REPO_URL}}`. `source.path: demo-output/{{SERVICE_NAME}}/k8s`. `destination.server: https://kubernetes.default.svc`. `syncPolicy.automated: {prune: true, selfHeal: true}`.

**Acceptance:** `yq eval . argo-template/rollout.yaml.tmpl argo-template/service.yaml.tmpl argo-template/application.yaml.tmpl` exits 0. `kubectl apply --dry-run=client -f argo-template/analysis-template.yaml` exits 0 (k3d must be running with Argo Rollouts installed).

---

### Phase 5 — Backstage visibility plugins (~30 min)

**Design intent:** Backstage is the unified visibility portal, not the execution layer. The Backstage Scaffolder is not used — AI agents replaced it. This phase adds the one custom plugin needed (`agent-activity`); all other visibility (ArgoCD status, Kubernetes health, GitHub info) comes from community plugins already available in the Backstage plugin marketplace and requires only configuration, not code.

**Community plugins to configure (no code needed):**
- `@backstage/plugin-argo-cd` — shows ArgoCD app health + sync status on the service entity page
- `@backstage/plugin-kubernetes` — shows pod status and recent events
- `@backstage/plugin-github-actions` — shows CI run history

**Custom plugin needed (code required):**

#### 5.1 — `backstage-plugin-agent-activity/`

**Prompt:**
> Create a minimal Backstage frontend plugin in `backstage-plugin-agent-activity/` that adds an "Agent Activity" tab to any service entity. This is the only custom UI needed — all other integrations (ArgoCD, Kubernetes, GitHub) use existing Backstage community plugins.
> - `package.json` — name `@gpb/backstage-plugin-agent-activity`, version `0.1.0`, peer deps: `@backstage/core-plugin-api`, `@backstage/plugin-catalog-react`, React 18.
> - `src/api/PaperclipApi.ts` — `PaperclipApiClient` class with method `getTickets(serviceName: string): Promise<Ticket[]>`. Fetches `${PAPERCLIP_URL}/api/companies/${companyId}/issues?service=${serviceName}`. Exports a `paperclipApiRef` ApiRef.
> - `src/components/AgentActivityCard.tsx` — React component that calls `PaperclipApiClient.getTickets`, renders a table of `{agent, status, updatedAt}` rows. Shows a loading skeleton while fetching. Shows an empty state if no tickets. Exported as `AgentActivityPage` (full-page tab).
> - Plugin entry point exports `AgentActivityPage` and `paperclipApiRef`.

**Acceptance criteria:**
- `npm run build` (or `tsc --noEmit`) inside the plugin directory exits 0.
- The component renders without runtime errors in isolation (no Backstage app required for the build check).

**Note:** Wiring this plugin into a running Backstage app is a stretch goal. The demo uses Backstage in docker-compose with the plugin mounted; full integration test requires a running Backstage + Paperclip stack.

---

### Phase 6 — Makefile + bootstrap (~25 min)

**Prompt for Claude Code:**
> Wire the Makefile targets. Set these variables at the top:
> ```
> PAPERCLIP_DIR ?= $(HOME)/github-repos/ai-tools/paperclip
> PAPERCLIP_URL ?= http://localhost:3100
> LOCALSTACK_URL ?= http://localhost:4566
> K3D_CLUSTER   ?= gpb-demo
> ARGOCD_NS     ?= argocd
> ```
>
> **`bootstrap`:**
> 1. `pip install -r requirements.txt -q`
> 2. `docker compose up -d` (starts LocalStack, registry, Prometheus, Grafana, Backstage)
> 3. Wait for LocalStack: `until curl -sf $(LOCALSTACK_URL)/_localstack/health | grep -q '"ecr": "running"'; do sleep 2; done` (max 60s)
> 4. Create k3d cluster if missing: `k3d cluster list | grep -q $(K3D_CLUSTER) || k3d cluster create $(K3D_CLUSTER) --port "8080:80@loadbalancer" --agents 1`
> 5. Install Argo CD into k3d: `kubectl create namespace $(ARGOCD_NS) --dry-run=client -o yaml | kubectl apply -f -` then `kubectl apply -n $(ARGOCD_NS) -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml` — wait for `argocd-server` deployment rollout
> 6. Install Argo Rollouts: `kubectl create namespace argo-rollouts --dry-run=client -o yaml | kubectl apply -f -` then `kubectl apply -n argo-rollouts -f https://github.com/argoproj/argo-rollouts/releases/latest/download/install.yaml`
> 7. Retrieve Argo CD admin password: `kubectl -n $(ARGOCD_NS) get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d > .argocd-password`
> 8. Start local Paperclip: `cd $(PAPERCLIP_DIR) && pnpm dev &` — write PID to `.paperclip-pid`. Wait with `until` loop on `$(PAPERCLIP_URL)/health` (max 60s)
> 9. `pnpm --prefix $(PAPERCLIP_DIR) paperclipai company import ./paperclip-template --dryRun` — fail fast on errors
> 10. `pnpm --prefix $(PAPERCLIP_DIR) paperclipai company import ./paperclip-template --target new --yes` — store returned company ID in `.paperclip-company-id`
> 11. Seed Backstage catalog location
> 12. Print "Ready. Run: make demo NAME=<service-name>"
>
> **`demo`:** validate `NAME` is set; load `.env`; read company ID from `.paperclip-company-id`; run `python adapters/ceo_fanout.py --name $(NAME) --company-id $$(cat .paperclip-company-id)`; poll with `while true; do curl -s $(PAPERCLIP_URL)/api/companies/$$(cat .paperclip-company-id)/issues | jq '.[] | {agent, status}'; sleep 5; done`.
>
> **`teardown`:**
> 1. For each `demo-output/*/infra/` run `tofu destroy -auto-approve`
> 2. `k3d cluster delete $(K3D_CLUSTER)`
> 3. `docker compose down -v`
> 4. Kill Paperclip: `kill $$(cat .paperclip-pid) 2>/dev/null || true`
> 5. `rm -f .paperclip-company-id .paperclip-pid .argocd-password`
>
> **`clean`:** `rm -rf demo-output/`.
>
> **`template-check`:** runs `pnpm --prefix $(PAPERCLIP_DIR) paperclipai company import ./paperclip-template --dryRun` only.

**Acceptance:** `make template-check` passes before `make bootstrap` is ever run. `make bootstrap` succeeds end to end: Paperclip starts on port 3100, Backstage starts on port 3000, template imports cleanly, company ID is stored in `.paperclip-company-id`.

---

### Phase 7 — End-to-end test (~30 min)

**Prompt:**
> Write `tests/e2e/test_full_demo.sh` and `tests/smoke/test_health_endpoint.sh`.
>
> `test_full_demo.sh`: (1) run `make template-check` and assert exit 0; (2) run `make bootstrap`; (3) run `make demo NAME=e2e-test-svc`; (4) poll the Paperclip API every 15s for up to 15 min until the conformance-auditor ticket reaches a terminal state; (5) assert the auditor's verdict JSON contains `"passed":true` for all 4 checks; (6) run `bash tests/smoke/test_health_endpoint.sh`; (7) run `make teardown`.
>
> `test_health_endpoint.sh`: retries `curl -sf http://localhost:8080/health` up to 30 times with 10s sleep (k3d exposes the service via its LoadBalancer on port 8080), asserts HTTP 200 and body contains `"status":"ok"`.

---

## 7. Sample prompts — copy-paste ready for first agent runs

These are the exact prompts to paste when testing each agent outside Paperclip (useful for debugging AGENTS.md logic before letting the orchestrator drive). Assume the template has been imported and a parent ticket `parent-onboard-hello-gpb-000` exists.

### 7.1 App Scaffolder — first-run prompt
```
You are the app-scaffolder agent. Read your AGENTS.md at
paperclip-template/agents/app-scaffolder/AGENTS.md.

Ticket: scaffold-hello-gpb-001
  service_name: hello-gpb
  package: com.gpb.hello
  github_owner: <user>
Parent: parent-onboard-hello-gpb-000

Execute your mission. Post structured JSON verdict to parent when complete.
```

### 7.2 EaC Provisioner — first-run prompt
```
You are the eac-provisioner agent. Read your AGENTS.md.

Ticket: provision-hello-gpb-002
  service_name: hello-gpb
  env: non-prod
  localstack_endpoint: http://localhost:4566
Parent: parent-onboard-hello-gpb-000

Execute. This targets LocalStack (no real AWS). Post outputs JSON
(ecr_repository_uri, k8s_namespace) to parent when complete.
```

### 7.3 Argo CD Deployer — first-run prompt
```
You are the argocd-deployer agent. Read your AGENTS.md.

Ticket: deploy-hello-gpb-003
  service_name: hello-gpb
Parent: parent-onboard-hello-gpb-000

Begin by polling parent for EaC outputs comment (ecr_repository_uri, k8s_namespace).
Once available, render argo-template/ manifests and create Argo CD application.
```

(Same pattern for observability-wirer, resilience-injector, backstage-registrar — all reference the same parent.)

### 7.4 Conformance Auditor — first-run prompt
```
You are the conformance-auditor agent — the join point. Read your AGENTS.md.

Ticket: audit-hello-gpb-007
Parent: parent-onboard-hello-gpb-000
Siblings: [001, 002, 003, 004, 005, 006]

Use adapters/ticket_join.py to wait for all siblings to close.
Then run all 4 validation checks. Post final verdict to parent.
```

---

## 8. Validation matrix — how Claude Code knows the build is correct

| # | Check | Command | Expected |
|---|---|---|---|
| 1 | Skills present | `find paperclip-template/skills -name SKILL.md \| wc -l` | 9 |
| 2 | Agents present | `find paperclip-template/agents -name AGENTS.md \| wc -l` | 8 |
| 3 | Company metadata | `test -f paperclip-template/COMPANY.md && test -f paperclip-template/README.md && test -f paperclip-template/LICENSE` | exit 0 |
| 4 | Frontmatter parses | `for f in paperclip-template/{COMPANY.md,agents/*/AGENTS.md,skills/*/SKILL.md}; do yq e --front-matter=extract . "$f" >/dev/null; done` | exit 0 |
| 5 | Slug consistency | Each AGENTS.md frontmatter `slug:` matches its parent directory name; same for SKILL.md | all match |
| 6 | Skill scripts executable | `find paperclip-template/skills -name '*.sh' -not -executable` | (empty) |
| 7 | Shell scripts lint | `find paperclip-template -name '*.sh' -exec shellcheck {} +` | exit 0 |
| 8 | Shell scripts lint | `shellcheck adapters/*.sh` | exit 0 |
| 9 | Microservice compiles | `mvn -f microservice-template compile` | BUILD SUCCESS |
| 10 | OpenTofu valid | `tofu -chdir=eac-template validate` | Success |
| 11 | Argo YAML parses | `yq eval . argo-template/rollout.yaml.tmpl argo-template/application.yaml.tmpl` | no errors |
| 12 | **Template dry-run clean** | `pnpm --prefix ~/github-repos/ai-tools/paperclip paperclipai company import ./paperclip-template --dryRun` | 8 agents + 9 skills reported, zero errors |
| 13 | Full local stack boots | `make bootstrap` — LocalStack + k3d + Argo CD + Paperclip all healthy | exit 0 |
| 14 | **Template imports** | `pnpm --prefix ~/github-repos/ai-tools/paperclip paperclipai company import ./paperclip-template --target new --yes` | returns company ID |
| 15 | LocalStack ECR reachable | `aws --endpoint-url http://localhost:4566 ecr describe-repositories` | exit 0 |
| 16 | k3d + Argo CD healthy | `kubectl -n argocd get deploy argocd-server -o jsonpath='{.status.readyReplicas}'` | `1` |
| 17 | E2E test passes | `bash tests/e2e/test_full_demo.sh` | exit 0 |

**Checks 4, 5, and 12 are the spec-compliance gates.** Do not proceed past Phase 3 without them green. Checks 15 and 16 must be green before Phase 4.

---

## 9. Risks & mitigations to call out in the generated README

Honest disclosure in the top-level README:

- **No real AWS.** All AWS API calls go to LocalStack. Behaviour is ~95% compatible but edge cases differ (IAM, tagging, some ECS features). To switch to real AWS, remove `AWS_ENDPOINT_URL` from `.env` and add real credentials.
- **LocalStack free tier limits.** LocalStack Community (free) supports ECR, CloudWatch Logs, IAM. ECS API exists but does not execute containers — that's why the container runtime is k3d, not LocalStack ECS.
- **k3d requires Docker.** Ensure Docker Desktop is running with ≥ 4 GB RAM allocated before `make bootstrap`.
- **Argo CD install fetches from GitHub.** `make bootstrap` installs Argo CD and Argo Rollouts from their public manifests. Pin versions in the Makefile for reproducibility.
- **Local OpenTofu state.** Demo uses local `.tfstate` per service under `demo-output/`. Concurrent demos with the same service name will conflict — enforce one demo at a time.
- **One concurrent demo at a time.** Local Paperclip + single k3d cluster assumes one in-flight onboarding.
- **Template is the source of truth.** Once imported, edits to `paperclip-template/` require re-import with `--collision replace` to propagate. Don't edit live agents in the Paperclip UI.

---

## 10. Stretch goals (only after all validation matrix checks are green)

1. Replace `make demo` with a real Backstage scaffolder template that POSTs to the same `ceo_fanout.py` adapter.
2. Wire the SCG — add a 10th skill `scg-query` for the Conformance Auditor.
3. Add Splunk + Dynatrace properly — stand up trials, uncomment Verify steps, demonstrate auto-rollback.
4. Add a second runtime — route one agent through a non-Claude adapter (e.g. `hermes_local`) to prove runtime portability.
5. Multi-service swarm — onboard 3 services concurrently; observe queue + budget controls.

---

## 11. Final instruction to Claude Code

Execute phases 0–7 in order. **Within Phase 1 and Phase 2, parallelize** — the 9 skills and 8 agents are independent units. Do not skip the acceptance criteria after each phase. **Specifically, do not start Phase 4 if checks #12, #15, and #16 in section 8 fail** — those gates prove the template is importable and the local stack (LocalStack + k3d + Argo CD) is healthy.

When complete, the repo at `gpb-agent-platform-demo/` should be a single `git clone && make bootstrap && make demo NAME=hello-gpb` away from a fully local, zero-cloud-cost parallel-agent demo.

---

## 12. Template versioning and distribution

The Paperclip template is a **first-class artifact** — version it, publish it, reuse it.

### 12.1 Versioning

- Bump `version:` in `paperclip-template/COMPANY.md` on every change.
- Semver: major for breaking agent contract changes, minor for new agents/skills, patch for bug fixes in scripts.
- Tag git releases matching the version (`template-v0.1.0`).

### 12.2 Publishing to a dedicated templates repo

Once the demo is working, promote the template to its own repo for reuse across GPB teams:

```bash
# From gpb-agent-platform-demo/
git subtree split --prefix=paperclip-template -b gpb-platform-demo-template
# Push to a dedicated repo
git push git@github.com:gpb/agent-templates.git gpb-platform-demo-template:main
```

Teams then import by git reference:

```bash
pnpm paperclipai company import gpb/agent-templates --target new
```

### 12.3 Updating live companies

When the template changes:

```bash
# In the team's Paperclip environment
pnpm paperclipai company import gpb/agent-templates \
  --target existing --companyId <their-company-id> \
  --collision replace
```

The spec's collision handling will merge new agents/skills and replace existing ones by slug. Tickets in flight keep their original agent config (Paperclip snapshots at dispatch time); new tickets use the updated config.

### 12.4 CI for the template repo

In the templates repo, add a GitHub Action that runs on every PR:

```yaml
name: validate-template
on: [pull_request]
jobs:
  dry-run:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with: { node-version: '20' }
      - run: pnpm paperclipai company import . --dryRun
      - run: |
          for f in COMPANY.md agents/*/AGENTS.md skills/*/SKILL.md; do
            yq e --front-matter=extract . "$f" >/dev/null
          done
```

That protects the template from merging invalid changes.

---

**End of plan.**
