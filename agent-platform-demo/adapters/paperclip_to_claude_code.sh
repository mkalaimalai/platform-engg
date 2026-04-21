#!/usr/bin/env bash
# Invoked by Paperclip's claude_local adapter on ticket dispatch.
# Reads ticket JSON from stdin, runs Claude Code, posts result back.
set -euo pipefail

PAPERCLIP_URL="${PAPERCLIP_URL:-http://localhost:3100}"

ticket=$(cat)
ticket_id=$(jq -r '.id' <<<"$ticket")
company_id=$(jq -r '.companyId // .company_id' <<<"$ticket")
agent_slug=$(jq -r '.assignee // .agent_slug' <<<"$ticket")
body=$(jq -r '.body' <<<"$ticket")

mkdir -p demo-output/audit
log="demo-output/audit/${ticket_id}.log"

{
  echo "--- agent: $agent_slug ticket: $ticket_id ---"
  printf '%s\n' "$body"
} | tee "$log" >&2

out=$(claude --print --dangerously-skip-permissions "$body" 2>&1 | tee -a "$log")

comment=$(jq -n --arg out "$out" --arg agent "$agent_slug" \
  '{author:$agent, body:$out}')

curl -sf -X POST -H 'Content-Type: application/json' -d "$comment" \
  "${PAPERCLIP_URL}/api/companies/${company_id}/issues/${ticket_id}/comments" >/dev/null

curl -sf -X PATCH -H 'Content-Type: application/json' \
  -d '{"status":"complete"}' \
  "${PAPERCLIP_URL}/api/companies/${company_id}/issues/${ticket_id}" >/dev/null
