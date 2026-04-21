#!/usr/bin/env bash
# Poll sibling tickets until all terminal or 30-min timeout. Used by Conformance Auditor.
set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 --company-id <id> --ticket-ids id1,id2,...
Env: PAPERCLIP_URL (default http://localhost:3100)
EOF
  exit "${1:-0}"
}

COMPANY_ID="" IDS=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --company-id) COMPANY_ID="$2"; shift 2 ;;
    --ticket-ids) IDS="$2"; shift 2 ;;
    --help|-h) usage 0 ;;
    *) echo "unknown arg: $1" >&2; usage 1 ;;
  esac
done
[[ -z "$COMPANY_ID" || -z "$IDS" ]] && usage 1
PAPERCLIP_URL="${PAPERCLIP_URL:-http://localhost:3100}"

IFS=',' read -r -a arr <<<"$IDS"
declare -A final
deadline=$(( $(date +%s) + 1800 ))

is_terminal() {
  case "$1" in complete|complete-with-issues|cancelled|blocked) return 0 ;; *) return 1 ;; esac
}

while (( $(date +%s) < deadline )); do
  all_done=1
  for id in "${arr[@]}"; do
    [[ -n "${final[$id]:-}" ]] && continue
    status=$(curl -sf "${PAPERCLIP_URL}/api/companies/${COMPANY_ID}/issues/${id}" \
      | jq -r '.status // "unknown"')
    if is_terminal "$status"; then
      final[$id]="$status"
    else
      all_done=0
    fi
  done
  (( all_done == 1 )) && break
  sleep 15
done

for id in "${arr[@]}"; do
  [[ -z "${final[$id]:-}" ]] && final[$id]="timeout"
done

json="{"
sep=""
for id in "${arr[@]}"; do
  json+="${sep}\"${id}\":\"${final[$id]}\""
  sep=","
done
json+="}"

jq -n --argjson f "$json" --arg ts "$(date -u +%FT%TZ)" \
  '{ts:$ts, adapter:"ticket_join", final:$f}'
