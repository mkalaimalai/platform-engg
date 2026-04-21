#!/usr/bin/env bash
# Ensure a CloudWatch log group exists in LocalStack.
set -euo pipefail

usage() { echo "Usage: $0 --group <name>"; exit "${1:-0}"; }

GROUP=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --group) GROUP="$2"; shift 2 ;;
    --help|-h) usage 0 ;;
    *) echo "unknown arg: $1" >&2; usage 1 ;;
  esac
done
[[ -z "$GROUP" ]] && usage 1

export AWS_ENDPOINT_URL="${AWS_ENDPOINT_URL:-http://localhost:4566}"
export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}"
export AWS_ACCESS_KEY_ID="${AWS_ACCESS_KEY_ID:-test}"
export AWS_SECRET_ACCESS_KEY="${AWS_SECRET_ACCESS_KEY:-test}"

existing=$(aws --endpoint-url "$AWS_ENDPOINT_URL" logs describe-log-groups \
  --log-group-name-prefix "$GROUP" \
  --query "logGroups[?logGroupName=='$GROUP'].logGroupName" --output text 2>/dev/null || echo "")

if [[ -n "$existing" && "$existing" != "None" ]]; then
  action="exists"
else
  aws --endpoint-url "$AWS_ENDPOINT_URL" logs create-log-group --log-group-name "$GROUP" >/dev/null
  action="created"
fi

jq -n --arg ts "$(date -u +%FT%TZ)" --arg group "$GROUP" --arg action "$action" \
  '{ts:$ts, skill:"localstack-cli", op:"logs_group_ensure", log_group:$group, action:$action}'
