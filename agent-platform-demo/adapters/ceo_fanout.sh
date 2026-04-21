#!/usr/bin/env bash
# Create the single parent "Onboard service <name>" ticket for the CEO agent.
# Uses Paperclip v0.3+ API: looks up agent UUID by urlKey, POSTs with
# assigneeAgentId and status=todo so the scheduler dispatches immediately.
set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 --name <service-name> --company-id <id> [--dry-run]
Env: PAPERCLIP_URL (default http://localhost:3100)
EOF
  exit "${1:-0}"
}

NAME="" COMPANY_ID="" DRY=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --name) NAME="$2"; shift 2 ;;
    --company-id) COMPANY_ID="$2"; shift 2 ;;
    --dry-run) DRY=1; shift ;;
    --help|-h) usage 0 ;;
    *) echo "unknown arg: $1" >&2; usage 1 ;;
  esac
done
[[ -z "$NAME" || -z "$COMPANY_ID" ]] && usage 1

PAPERCLIP_URL="${PAPERCLIP_URL:-http://localhost:3100}"

ceo_id=$(curl -sf "${PAPERCLIP_URL}/api/companies/${COMPANY_ID}/agents" \
  | jq -r '[.[] | select(.urlKey == "ceo" or .name == "CEO")] | .[0].id // empty')

if [[ -z "$ceo_id" ]]; then
  echo "CEO agent not found in company ${COMPANY_ID}" >&2
  exit 1
fi

body=$(jq -n \
  --arg name "$NAME" \
  --arg ceo "$ceo_id" \
  '{
    title: ("Onboard service " + $name),
    description: ("Onboard a new microservice named " + $name + ". Follow your AGENTS.md: use the paperclipCreateIssue tool to fan out six parallel child tickets (app-scaffolder, eac-provisioner, observability-wirer, resilience-injector, backstage-registrar, argocd-deployer), then one conformance-auditor ticket that depends on all six. Look up each worker agent id with paperclipListAgents, set assigneeAgentId and status=\"todo\" on every child ticket."),
    assigneeAgentId: $ceo,
    status: "todo",
    priority: "high"
  }')

if [[ "$DRY" -eq 1 ]]; then
  echo "$body" | jq .
  exit 0
fi

resp=$(curl -sf -X POST \
  -H 'Content-Type: application/json' \
  -d "$body" \
  "${PAPERCLIP_URL}/api/companies/${COMPANY_ID}/issues")

echo "$resp" | jq -r '.id'
