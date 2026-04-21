#!/usr/bin/env bash
# Create the single parent "Onboard service <name>" ticket for the CEO.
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

body=$(jq -n --arg name "$NAME" \
  '{assignee:"ceo", title:("Onboard service " + $name),
    body:("Onboard a new microservice named " + $name + ". Fan out six parallel tickets plus the conformance auditor as defined in your AGENTS.md."),
    metadata:{service_name:$name, env:"non-prod"}}')

if [[ "$DRY" -eq 1 ]]; then
  echo "$body" | jq .
  exit 0
fi

resp=$(curl -sf -X POST \
  -H 'Content-Type: application/json' \
  -d "$body" \
  "${PAPERCLIP_URL}/api/companies/${COMPANY_ID}/issues")

echo "$resp" | jq -r '.url // .id'
