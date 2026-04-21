# Parallel Multi-Agent Platform Demo — v2
## Implementation Plan for Claude Code

> **This supersedes v1.** The Paperclip configuration now conforms to the **Agent Companies v1 spec** (`agentcompanies/v1`), which means the company definition becomes a portable, importable folder tree rather than an inline YAML file. Everything else (microservice, EaC, Harness pipeline, Backstage plugin, AWS target, adapters, validation matrix) is unchanged.
>
> **Changed in v2:** Section 2 (repo layout), Phase 0 (scaffold), Phase 1 (skills now under `paperclip-template/skills/`), Phase 2 (agents now under `paperclip-template/agents/` as AGENTS.md), Phase 3 (Paperclip config becomes COMPANY.md + README), Phase 6 (Makefile bootstrap uses Paperclip CLI), Section 8 (validation counts updated), plus a new Section 12 on template versioning and distribution.
>
> **Reviewed corrections (v2.1):** Docker image replaced with local `pnpm dev` bootstrap; `npx companies.sh` replaced with `pnpm paperclipai company import`; CLI flags corrected (`--dryRun`, `--yes`); `kind:` field added to all agent/skill frontmatter; CEO fan-out ownership clarified; Phases 4 & 5 written from scratch; `requirements.txt` added; macOS `watch` workaround noted.
>
> **LocalStack update (v2.2):** All AWS services (ECR, ECS, ELB, CloudWatch) now run locally via LocalStack on port 4566. No real AWS account or credentials needed. Terraform pointed at LocalStack endpoint. `aws-cli` skill scripts use `AWS_ENDPOINT_URL`. ECS container runtime replaced with k3d (local Kubernetes in Docker) since LocalStack ECS doesn't execute containers. Harness replaced with Argo CD + Argo Rollouts (blue-green) running in k3d. `harness-cli` skill replaced with `argocd-cli` skill. `harness-pipeline-author` agent replaced with `argocd-deployer` agent.
>
> **Audience for this doc:** Claude Code. Read top to bottom and execute.
>
> **Time budget:** ~4–6 hours of Claude Code work end to end on a single repo.

---

## 0. Read this first (constraints + ground rules)

- **MCP is disabled.** Every integration is a bash or Python script wrapped inside a Skill. Do not propose MCP servers.
- **Backstage is view-only in this demo.** It registers the new entity and renders the Paperclip activity. The scaffolding *trigger* is a single CLI call (`make demo`) for simplicity.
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

After Claude Code finishes the build, a developer runs:

```bash
make bootstrap          # one-time: starts paperclip + backstage, imports template
make demo NAME=hello-gpb
```

Then within ~10 minutes:

1. Paperclip CEO agent receives the goal, fans out **6 parallel tickets**.
2. The 6 worker agents execute concurrently.
3. Conformance Auditor waits for all 6 to close, runs validation, posts verdict.
4. LocalStack has ECR repo + CloudWatch log group; k3d has VPC namespace + deployment.
5. Argo CD application exists with blue-green Rollout strategy via Argo Rollouts.
6. Service registered in Backstage catalog; "Agent Activity" tab shows full ticket history.
7. `curl http://localhost:8080/health` returns `200 OK` (routed through k3d ingress).

`make teardown` removes everything cleanly.

---

## 2. Repo layout (Claude Code: create exactly this)

```
gpb-agent-platform-demo/
├── README.md
├── Makefile                              # bootstrap, demo, teardown
├── docker-compose.yml                    # paperclip + postgres + backstage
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
│       ├── aws-cli/
│       │   ├── SKILL.md
│       │   └── scripts/{ecr_ensure.sh, ecs_describe.sh}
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
│   ├── ceo_fanout.py                     # `make demo` calls this — creates 6 parallel tickets
│   ├── paperclip_to_claude_code.sh       # heartbeat → claude code session
│   └── ticket_join.py                    # Conformance Auditor waits on siblings
│
├── demo-output/                          # generated by `make demo` — gitignored
│   └── <service-name>/
│
└── tests/
    ├── e2e/test_full_demo.sh
    └── smoke/test_health_endpoint.sh
```

**Key v2 change:** no more top-level `claude-agents/` or `shared-skills/` directories. Paperclip's `claude_local` adapter handles `~/.claude/skills/` symlinking at runtime based on each agent's declared skill access.

---

## 3. The microservice (unchanged from v1)

Spring Boot 3 + Java 21, `/health` endpoint, multi-stage Dockerfile, Prometheus via Actuator. See Phase 4.

## 4. The local infrastructure target

ECR repo + CloudWatch log group provisioned in **LocalStack** via OpenTofu. Container runtime is **k3d** (local Kubernetes in Docker). OpenTofu uses the Kubernetes provider to create a namespace, `Rollout` resource (Argo Rollouts), and `Service`. ingress-nginx routes `localhost:8080` → pods. Zero cloud cost; `make teardown` destroys all. See Phase 4.

## 5. The Argo CD pipeline (replaces Harness)

Argo CD deployed into k3d. **Argo Rollouts** handles blue-green strategy (stable/canary `ReplicaSet` swap). Prometheus + Grafana in docker-compose simulate the Verify/analysis step (AnalysisTemplate queries Prometheus for error rate). Replaces Harness entirely. See Phase 4.

---

## 6. Build sequence — phase by phase

### Phase 0 — Repo skeleton (10 min)

**Goal:** Empty repo with the directory tree from section 2, `.gitignore`, `README.md` stub, `Makefile` with placeholder targets, `docker-compose.yml` for Paperclip + Postgres + Backstage, and the `paperclip-template/` scaffolding files.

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

#### 1.1 — `paperclip-template/skills/backstage-cli/`

**Prompt:**
> Create `SKILL.md` (spec-compliant frontmatter with `schema: agentcompanies/v1`, slug `backstage-cli`, key `backstage-cli`, env inputs `BACKSTAGE_URL` and `BACKSTAGE_TOKEN`, operations `register` and `validate`) plus scripts. `scripts/catalog_register.py` POSTs a catalog-info.yaml URL to `${BACKSTAGE_URL}/api/catalog/locations` — idempotent: check existing locations first. `scripts/entity_validate.py` runs `backstage-cli config:check` against an entity file. Output structured JSON logs: `{"ts":..., "skill":"backstage-cli", "op":..., "target":..., "result":...}`. Cross-skill rule: never trigger Harness pipelines; never run Terraform.

#### 1.2 — `paperclip-template/skills/argocd-cli/`

**Prompt:**
> Create `SKILL.md` (spec frontmatter, `kind: skill`, slug `argocd-cli`, env inputs `ARGOCD_URL`, `ARGOCD_USERNAME`, `ARGOCD_PASSWORD`, operations `app_create`, `rollout_status`, `analysis_template_ensure`) plus 3 scripts.
> `scripts/app_create.py` — idempotent: checks `argocd app get <name>`, creates via `argocd app create` if missing. Accepts `--name`, `--repo`, `--path`, `--dest-namespace`. Outputs app name + sync status as JSON.
> `scripts/rollout_status.py` — polls `kubectl argo rollouts get rollout <name> -n <ns>` every 10s up to `--timeout` seconds. Returns JSON `{"phase": "...", "ready": true|false}`.
> `scripts/analysis_template_ensure.py` — applies `argo-template/analysis-template.yaml` via `kubectl apply`; idempotent. Verifies the AnalysisTemplate exists in the target namespace.
> Cross-skill rule: never run Terraform; never push images to registry.

#### 1.3 — `paperclip-template/skills/terraform-cli/`

**Prompt:**
> Create `SKILL.md` (spec frontmatter, slug `terraform-cli`, env inputs `AWS_REGION` and `PAPERCLIP_TICKET_ID` and `PAPERCLIP_APPROVAL_TOKEN`, operations `plan`, `apply`). `scripts/plan_with_policy.sh` runs `terraform init && terraform plan -out=tf.plan`, then `infracost breakdown` if available, writes JSON summary. `scripts/apply_gated.sh` reads `PAPERCLIP_TICKET_ID` and `PAPERCLIP_APPROVAL_TOKEN`; if env=prod and approval token is missing, **refuse and exit 1** with a clear message. Otherwise run `terraform apply -auto-approve tf.plan`. Cross-skill rule: never call AWS CLI directly; use Terraform data sources.

#### 1.4 — `paperclip-template/skills/localstack-cli/`

**Prompt:**
> Create `SKILL.md` (spec frontmatter, `kind: skill`, slug `localstack-cli`, env inputs `AWS_ENDPOINT_URL` defaulting to `http://localhost:4566`, `AWS_DEFAULT_REGION` defaulting to `us-east-1`, `AWS_ACCESS_KEY_ID` defaulting to `test`, `AWS_SECRET_ACCESS_KEY` defaulting to `test`, operations `ecr_ensure`, `logs_group_ensure`, `health_check`).
> All scripts pass `--endpoint-url $AWS_ENDPOINT_URL` to every `aws` CLI call.
> `scripts/ecr_ensure.sh` — creates ECR repo if missing via `aws ecr describe-repositories` + `aws ecr create-repository`. Outputs repo URI as JSON.
> `scripts/logs_group_ensure.sh` — creates CloudWatch log group if missing via `aws logs describe-log-groups` + `aws logs create-log-group`. Accepts `--group-name`.
> `scripts/health_check.sh` — GETs `$AWS_ENDPOINT_URL/_localstack/health`, asserts `ecr` and `logs` services are running, exits 0 or 1. Used by `make bootstrap` to gate on LocalStack readiness.
> Cross-skill rule: read-mostly; only `ecr_ensure` and `logs_group_ensure` mutate.

#### 1.5 — `paperclip-template/skills/docker-cli/`

**Prompt:**
> Create `SKILL.md` (spec frontmatter, slug `docker-cli`, operations `build_and_push`) plus `scripts/build_and_push.sh` taking `--context <dir> --image <name> --tag <tag>`. Authenticate via `aws ecr get-login-password`, build multi-stage image, push both `<tag>` and `latest`. Output full image URI as JSON to stdout.

#### 1.6 — `paperclip-template/skills/otel-config/`

**Prompt:**
> Create `SKILL.md` (spec frontmatter, `kind: skill`, slug `otel-config`, operations `render_collector`) plus `scripts/render_collector.py` taking `--service-name`, optional `--loki-url` (default `http://localhost:3100` — note: Loki port, not Paperclip), optional `--prometheus-url` (default `http://localhost:9090`). Renders OpenTelemetry Collector YAML with exporters:
> - `prometheusremotewrite` exporter always (writes metrics to Prometheus)
> - `loki` exporter always (ships logs to Grafana Loki if `--loki-url` set)
> - `awslogs` exporter pointed at LocalStack `AWS_ENDPOINT_URL` for log group archival (always present, uses env vars)
> Output file goes to `demo-output/<service-name>/observability/otel-collector.yaml`.

#### 1.7 — `paperclip-template/skills/resilience4j-codemod/`

**Prompt:**
> Create `SKILL.md` (spec frontmatter, slug `resilience4j-codemod`, operations `inject_patterns`) plus `scripts/inject_patterns.py` taking `--service-dir <dir>` and `--patterns circuit-breaker,retry,bulkhead`. For Spring Boot Java 21: (a) add `io.github.resilience4j:resilience4j-spring-boot3` to pom.xml if missing, (b) add `resilience4j.*` config blocks to application.yml, (c) add `@CircuitBreaker(name="default")` to controllers. Use real Java/XML/YAML parsers, not regex. Idempotent.

#### 1.8 — `paperclip-template/skills/archunit-runner/`

**Prompt:**
> Create `SKILL.md` (spec frontmatter, slug `archunit-runner`, operations `run_tests`) plus `scripts/run_archunit.sh` taking `--service-dir <dir>`. If no tests exist, write a default `ArchitectureTest.java` asserting: (a) controllers depend only on services, (b) no field injection, (c) all controllers have `@RestController`, (d) packages follow `com.gpb.<service>.{controller,service,repository}`. Run via Maven, output JSON `{"passed":true|false, "violations":[...]}`.

#### 1.9 — `paperclip-template/skills/github-cli/`

**Prompt:**
> Create `SKILL.md` (spec frontmatter, slug `github-cli`, env input `GH_TOKEN`, operations `repo_ensure`) plus `scripts/repo_ensure.sh` taking `--name <repo>` and `--owner <owner>`. Uses `gh repo view`; creates private repo via `gh repo create` if missing. Outputs clone URL as JSON. Idempotent.

**Acceptance for Phase 1:** All 10 skills exist (`backstage-cli`, `argocd-cli`, `terraform-cli`, `localstack-cli`, `docker-cli`, `otel-config`, `resilience4j-codemod`, `archunit-runner`, `github-cli`, plus the `localstack-cli` added above), each with spec-compliant `SKILL.md` frontmatter. `bash -n` passes on every script. Each script's `--help` prints usage. YAML frontmatter parses cleanly under `yq eval` on every `SKILL.md`.

**Also create** `requirements.txt` at repo root listing all Python dependencies used by skill scripts and adapters: `requests`, `ruamel.yaml`, `lxml`, `boto3`. This file is installed by `bootstrap` before running any Python scripts.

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
> Write the App Scaffolder AGENTS.md. Spec frontmatter: slug `app-scaffolder`, adapter `claude_local`, reports_to `ceo`, `heartbeat: event`, budget `$30`, skills: `[github-cli]`, forbidden_skills: `[harness-cli, terraform-cli, aws-cli]`. Mission: copy `microservice-template/` to `demo-output/<service-name>/`, render templated values, push to GitHub via github-cli skill. Definition of done: `mvn compile` succeeds on the rendered source; repo pushed; parent ticket comment includes clone URL.

#### 2.3 — `paperclip-template/agents/eac-provisioner/AGENTS.md`

**Prompt:**
> Write the EaC Provisioner AGENTS.md. Spec frontmatter: `kind: agent`, slug `eac-provisioner`, reports_to `ceo`, budget `$30`, skills: `[terraform-cli, localstack-cli]`, forbidden_skills: `[argocd-cli, resilience4j-codemod, github-cli]`. Mission: (1) run `localstack_cli.health_check` to confirm LocalStack is ready; (2) run `localstack_cli.ecr_ensure` and `localstack_cli.logs_group_ensure`; (3) copy `eac-template/` to `demo-output/<service-name>/infra/`, set `TF_VAR_localstack_endpoint=$AWS_ENDPOINT_URL`; (4) run `plan_with_policy.sh` then `apply_gated.sh` (env=non-prod bypasses approval). Definition of done: Terraform state shows ECR repo + k8s namespace + Rollout resource; outputs JSON posted to parent ticket with ECR URI and k8s namespace name.

#### 2.4 — `paperclip-template/agents/argocd-deployer/AGENTS.md`

**Prompt:**
> Write the Argo CD Deployer AGENTS.md. Spec frontmatter: `kind: agent`, slug `argocd-deployer`, reports_to `ceo`, budget `$30`, skills: `[argocd-cli, localstack-cli]`, forbidden_skills: `[terraform-cli, github-cli, docker-cli, resilience4j-codemod]`. Mission: after EaC Provisioner posts outputs (ECR URI + k8s namespace) to the parent ticket, render `argo-template/rollout.yaml.tmpl`, `service.yaml.tmpl`, and `application.yaml.tmpl` substituting service name and image URI. Apply manifests via `kubectl apply`, then call `argocd_cli.app_create` and `analysis_template_ensure`. Wait pattern: poll parent ticket for EaC outputs comment every 30s, max 15 min. Definition of done: `argocd app get <name>` returns Healthy + Synced; Rollout phase is `Healthy`; comment posted to parent with Argo CD app URL.

#### 2.5 — `paperclip-template/agents/observability-wirer/AGENTS.md`

**Prompt:**
> Write the Observability Wirer AGENTS.md. Spec frontmatter: slug `observability-wirer`, reports_to `ceo`, budget `$30`, skills: `[otel-config, aws-cli]`, forbidden_skills: `[terraform-cli, harness-cli, resilience4j-codemod]`. Mission: generate `otel-collector.yaml` in `demo-output/<service-name>/observability/` using the otel-config skill with placeholder CloudWatch log group (EaC Provisioner replaces at its apply step). May run in parallel with App Scaffolder — no dependency on EaC outputs.

#### 2.6 — `paperclip-template/agents/resilience-injector/AGENTS.md`

**Prompt:**
> Write the Resilience Injector AGENTS.md. Spec frontmatter: slug `resilience-injector`, reports_to `ceo`, budget `$30`, skills: `[resilience4j-codemod]`, forbidden_skills: `[harness-cli, terraform-cli, aws-cli, docker-cli]`. Mission: after App Scaffolder posts "source tree ready" comment, run resilience4j-codemod with `circuit-breaker,retry,bulkhead`. Wait pattern: poll App Scaffolder's ticket for "complete" status, max 5 min. Definition of done: pom.xml has resilience4j dependency; application.yml has resilience4j block; at least one controller annotated; `mvn compile` still passes.

#### 2.7 — `paperclip-template/agents/backstage-registrar/AGENTS.md`

**Prompt:**
> Write the Backstage Registrar AGENTS.md. Spec frontmatter: slug `backstage-registrar`, reports_to `ceo`, budget `$30`, skills: `[backstage-cli]`, forbidden_skills: everything else. Mission: render `catalog-info.yaml` from template (using repo URL from App Scaffolder's ticket comment), call `catalog_register.py`. Wait pattern: poll App Scaffolder for repo URL. Definition of done: `GET ${BACKSTAGE_URL}/api/catalog/entities` includes the new component.

#### 2.8 — `paperclip-template/agents/conformance-auditor/AGENTS.md`

**Prompt:**
> Write the Conformance Auditor AGENTS.md — the JOIN POINT. Spec frontmatter: `kind: agent`, slug `conformance-auditor`, reports_to `ceo`, budget `$40`, skills: `[archunit-runner, localstack-cli, backstage-cli, argocd-cli]` (all read-only modes), `heartbeat: event`, `depends_on: [app-scaffolder-ticket, eac-provisioner-ticket, argocd-deployer-ticket, observability-wirer-ticket, resilience-injector-ticket, backstage-registrar-ticket]`. Mission: use `adapters/ticket_join.py` to wait for all 6 siblings to close, then run 4 checks: (a) archunit-runner on service dir, (b) HTTP GET `http://localhost:8080/health` (retry 30×10s — routed through k3d ingress), (c) catalog entity exists in Backstage, (d) `argocd_cli.rollout_status` returns `ready: true`. Post single JSON verdict to CEO ticket with all 4 results. On failure, status = "complete-with-issues" not "failed" — failures are reportable, not fatal.

**Acceptance for Phase 2:** All 8 AGENTS.md files exist, each enumerates `skills` and `forbidden_skills` explicitly and *consistently* (what's in `skills` is not in `forbidden_skills`). Each has a definition-of-done checklist. `yq eval` parses all 8 frontmatters.

---

### Phase 3 — Paperclip template metadata (~20 min)

This phase creates the three spec-required top-level files that make `paperclip-template/` importable.

#### 3.1 — `paperclip-template/COMPANY.md`

**Prompt:**
> Write `paperclip-template/COMPANY.md` with YAML frontmatter: `schema: agentcompanies/v1`, `name: GPB Platform Demo`, `slug: gpb-platform-demo`, `description: Parallel multi-agent service onboarding for GPB — Backstage trigger, Harness pipelines, AWS Fargate, governance via Paperclip`, `version: 0.1.0`, `authors: [{name: Madhu Kalaimalai, github: mkalaimalai}]`, `goals:` (two items: onboarding with baked-in conformance+observability+resilience; full audit trail). List all 8 agent slugs under `agents:` (`ceo`, `app-scaffolder`, `eac-provisioner`, `argocd-deployer`, `observability-wirer`, `resilience-injector`, `backstage-registrar`, `conformance-auditor`) and all 10 skill slugs under `skills:` (`backstage-cli`, `argocd-cli`, `terraform-cli`, `localstack-cli`, `docker-cli`, `otel-config`, `resilience4j-codemod`, `archunit-runner`, `github-cli`, plus `localstack-cli`). Add a `governance:` block with: `approval_gates: [{labels: [env:prod, op:apply], required_role: board}]` and `budgets: {global_circuit_breaker_pct: 150}`. Body: one paragraph explaining the parallel fan-out org chart plus an ASCII diagram.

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

#### 3.5 — `adapters/ceo_fanout.py`

**Prompt:**
> Write `adapters/ceo_fanout.py` — the script `make demo` calls. Accepts `--name <service-name>` and `--company-id <id>`. POSTs to Paperclip's API (`$PAPERCLIP_URL/api/companies/<company-id>/issues`) to create **one parent ticket only**, assigned to agent `ceo`, with title "Onboard service <name>". The CEO agent is responsible for fanning out the 6 child tickets and 1 auditor ticket when it wakes — `ceo_fanout.py` does NOT create those. Supports `--dry-run` that prints the parent ticket it would create without POSTing. Prints the Paperclip dashboard URL after creation.

#### 3.6 — `adapters/paperclip_to_claude_code.sh`

**Prompt:**
> Write `adapters/paperclip_to_claude_code.sh` — invoked by Paperclip's claude_local adapter on ticket dispatch. Receives ticket JSON on stdin, extracts agent slug and ticket body, runs the Claude Code session with the working directory pointing at the demo repo root. On completion, posts stdout back to Paperclip as a ticket comment, closes the ticket. Captures all output for audit.

#### 3.7 — `adapters/ticket_join.py`

**Prompt:**
> Write `adapters/ticket_join.py` — used by Conformance Auditor. Polls Paperclip API for sibling ticket statuses every 15s, returns when all are closed (any terminal state), timeout 30 min. Returns dict `{ticket_id: final_status}`.

**Acceptance for Phase 3:** `pnpm --prefix ~/github-repos/ai-tools/paperclip paperclipai company import ./paperclip-template --dryRun` prints a valid import preview showing 8 agents + 9 skills + company metadata with no errors. `python adapters/ceo_fanout.py --name test --company-id test --dry-run` prints the parent ticket it would create.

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

### Phase 5 — Backstage view-only plugin (~30 min)

#### 5.1 — `backstage-plugin-agent-activity/`

**Prompt:**
> Create a minimal Backstage frontend plugin in `backstage-plugin-agent-activity/` that adds an "Agent Activity" tab to any service entity:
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
| 1 | Skills present | `find paperclip-template/skills -name SKILL.md \| wc -l` | 10 |
| 2 | Agents present | `find paperclip-template/agents -name AGENTS.md \| wc -l` | 8 |
| 3 | Company metadata | `test -f paperclip-template/COMPANY.md && test -f paperclip-template/README.md && test -f paperclip-template/LICENSE` | exit 0 |
| 4 | Frontmatter parses | `for f in paperclip-template/{COMPANY.md,agents/*/AGENTS.md,skills/*/SKILL.md}; do yq e --front-matter=extract . "$f" >/dev/null; done` | exit 0 |
| 5 | Slug consistency | Each AGENTS.md frontmatter `slug:` matches its parent directory name; same for SKILL.md | all match |
| 6 | Skill scripts executable | `find paperclip-template/skills -name '*.sh' -not -executable` | (empty) |
| 7 | Shell scripts lint | `find paperclip-template -name '*.sh' -exec shellcheck {} +` | exit 0 |
| 8 | Python scripts lint | `ruff check paperclip-template adapters` | exit 0 |
| 9 | Microservice compiles | `mvn -f microservice-template compile` | BUILD SUCCESS |
| 10 | OpenTofu valid | `tofu -chdir=eac-template validate` | Success |
| 11 | Argo YAML parses | `yq eval . argo-template/rollout.yaml.tmpl argo-template/application.yaml.tmpl` | no errors |
| 12 | **Template dry-run clean** | `pnpm --prefix ~/github-repos/ai-tools/paperclip paperclipai company import ./paperclip-template --dryRun` | 8 agents + 10 skills reported, zero errors |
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

## 10. Stretch goals (only after section 8 is green)

1. Replace `make demo` with a real Backstage scaffolder template that POSTs to the same `ceo_fanout.py` adapter.
2. Wire the SCG — add a 10th skill `scg-query` for the Conformance Auditor.
3. Add Splunk + Dynatrace properly — stand up trials, uncomment Verify steps, demonstrate auto-rollback.
4. Add a second runtime — route one agent through a non-Claude adapter (e.g. `hermes_local`) to prove runtime portability.
5. Multi-service swarm — onboard 3 services concurrently; observe queue + budget controls.

---

## 11. Final instruction to Claude Code

Execute phases 0–7 in order. **Within Phase 1 and Phase 2, parallelize** — the 9 skills and 8 agents are independent units. Do not skip the acceptance criteria after each phase. **Specifically, do not start Phase 4 if check #12 in section 8 (`--dryRun` clean) fails** — that's the gate that proves the template is importable.

When complete, the repo at `gpb-agent-platform-demo/` should be a single `git clone && make bootstrap && make demo NAME=hello-gpb` away from a fully local, zero-cloud-cost parallel-agent demo (LocalStack + k3d + Argo CD + Paperclip).

---

## 12. Template versioning and distribution (new in v2)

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
