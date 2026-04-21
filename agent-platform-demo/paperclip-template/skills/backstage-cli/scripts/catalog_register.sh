#!/usr/bin/env bash
# Register a catalog-info.yaml location with Backstage. Idempotent.
set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 --target <catalog-info-yaml-url>
Env: BACKSTAGE_URL (required), BACKSTAGE_TOKEN (required)
EOF
  exit "${1:-0}"
}

TARGET=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --target) TARGET="$2"; shift 2 ;;
    --help|-h) usage 0 ;;
    *) echo "unknown arg: $1" >&2; usage 1 ;;
  esac
done

[[ -z "$TARGET" ]] && { echo "missing --target" >&2; usage 1; }

if [[ -z "${BACKSTAGE_URL:-}" ]]; then
  jq -n --arg ts "$(date -u +%FT%TZ)" --arg target "$TARGET" \
    '{ts:$ts, skill:"backstage-cli", op:"register", target:$target, result:"skipped-no-backstage"}'
  exit 0
fi
: "${BACKSTAGE_TOKEN:?BACKSTAGE_TOKEN required when BACKSTAGE_URL is set}"

auth=(-H "Authorization: Bearer ${BACKSTAGE_TOKEN}")

existing=$(curl -sf "${auth[@]}" "${BACKSTAGE_URL}/api/catalog/locations" \
  | jq -r --arg t "$TARGET" '.[] | select(.data.target == $t) | .data.id' \
  || true)

if [[ -n "$existing" ]]; then
  result="already-registered"
else
  body=$(jq -n --arg t "$TARGET" '{type:"url", target:$t}')
  curl -sf -X POST "${auth[@]}" -H 'Content-Type: application/json' \
    -d "$body" "${BACKSTAGE_URL}/api/catalog/locations" >/dev/null
  result="registered"
fi

jq -n \
  --arg ts "$(date -u +%FT%TZ)" \
  --arg target "$TARGET" \
  --arg result "$result" \
  '{ts:$ts, skill:"backstage-cli", op:"register", target:$target, result:$result}'
