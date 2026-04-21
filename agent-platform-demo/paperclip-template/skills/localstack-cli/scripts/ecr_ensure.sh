#!/usr/bin/env bash
# Ensure an ECR repo exists in LocalStack.
set -euo pipefail

usage() { echo "Usage: $0 --repo <name>"; exit "${1:-0}"; }

REPO=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo) REPO="$2"; shift 2 ;;
    --help|-h) usage 0 ;;
    *) echo "unknown arg: $1" >&2; usage 1 ;;
  esac
done
[[ -z "$REPO" ]] && usage 1

export AWS_ENDPOINT_URL="${AWS_ENDPOINT_URL:-http://localhost:4566}"
export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}"
export AWS_ACCESS_KEY_ID="${AWS_ACCESS_KEY_ID:-test}"
export AWS_SECRET_ACCESS_KEY="${AWS_SECRET_ACCESS_KEY:-test}"

if aws --endpoint-url "$AWS_ENDPOINT_URL" ecr describe-repositories \
     --repository-names "$REPO" >/tmp/ecr.json 2>/dev/null; then
  action="exists"
else
  aws --endpoint-url "$AWS_ENDPOINT_URL" ecr create-repository \
    --repository-name "$REPO" >/tmp/ecr.json
  action="created"
fi

uri=$(jq -r '.repositories[0].repositoryUri // .repository.repositoryUri' /tmp/ecr.json)

jq -n --arg ts "$(date -u +%FT%TZ)" --arg repo "$REPO" \
      --arg uri "$uri" --arg action "$action" \
  '{ts:$ts, skill:"localstack-cli", op:"ecr_ensure", repo:$repo, repo_uri:$uri, action:$action}'
