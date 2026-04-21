#!/usr/bin/env bash
# Assert LocalStack ecr + logs services are running.
set -euo pipefail

usage() { echo "Usage: $0"; exit "${1:-0}"; }
[[ "${1:-}" == "--help" || "${1:-}" == "-h" ]] && usage 0

export AWS_ENDPOINT_URL="${AWS_ENDPOINT_URL:-http://localhost:4566}"

health=$(curl -sf "${AWS_ENDPOINT_URL}/_localstack/health") || {
  jq -n --arg ts "$(date -u +%FT%TZ)" \
    '{ts:$ts, skill:"localstack-cli", op:"health_check", status:"unreachable"}'
  exit 1
}

ok=$(jq -r '(.services.ecr == "running" or .services.ecr == "available")
         and (.services.logs == "running" or .services.logs == "available")' <<<"$health")

jq -n --arg ts "$(date -u +%FT%TZ)" --argjson ok "$ok" --argjson services "$(jq .services <<<"$health")" \
  '{ts:$ts, skill:"localstack-cli", op:"health_check", ok:$ok, services:$services}'

[[ "$ok" == "true" ]]
