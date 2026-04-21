#!/usr/bin/env bash
# Build a Docker image and push to LocalStack ECR.
set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 --context <dir> --image <repo-uri> --tag <tag>
EOF
  exit "${1:-0}"
}

CTX="" IMAGE="" TAG=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --context) CTX="$2"; shift 2 ;;
    --image) IMAGE="$2"; shift 2 ;;
    --tag) TAG="$2"; shift 2 ;;
    --help|-h) usage 0 ;;
    *) echo "unknown arg: $1" >&2; usage 1 ;;
  esac
done
[[ -z "$CTX" || -z "$IMAGE" || -z "$TAG" ]] && usage 1

export AWS_ENDPOINT_URL="${AWS_ENDPOINT_URL:-http://localhost:4566}"
export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}"
export AWS_ACCESS_KEY_ID="${AWS_ACCESS_KEY_ID:-test}"
export AWS_SECRET_ACCESS_KEY="${AWS_SECRET_ACCESS_KEY:-test}"

ECR_HOST="${IMAGE%%/*}"

aws ecr get-login-password --region "$AWS_DEFAULT_REGION" --endpoint-url "$AWS_ENDPOINT_URL" \
  | docker login --username AWS --password-stdin "$ECR_HOST" >/dev/null

docker build -t "${IMAGE}:${TAG}" -t "${IMAGE}:latest" "$CTX" >/tmp/docker-build.log 2>&1
docker push "${IMAGE}:${TAG}" >/tmp/docker-push.log 2>&1
docker push "${IMAGE}:latest" >>/tmp/docker-push.log 2>&1

jq -n --arg ts "$(date -u +%FT%TZ)" --arg uri "${IMAGE}:${TAG}" --arg latest "${IMAGE}:latest" \
  '{ts:$ts, skill:"docker-cli", op:"build_and_push", image_uri:$uri, latest:$latest}'
