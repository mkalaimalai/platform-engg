#!/usr/bin/env bash
# End-to-end: bootstrap → demo → audit pass → smoke → teardown.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

NAME="${NAME:-e2e-test-svc}"
PAPERCLIP_URL="${PAPERCLIP_URL:-http://localhost:3100}"

echo "==> template-check"
make template-check

echo "==> bootstrap"
make bootstrap

echo "==> demo $NAME"
NAME="$NAME" make demo &
DEMO_PID=$!
trap 'kill $DEMO_PID 2>/dev/null || true' EXIT

CID=$(cat .paperclip-company-id)
deadline=$(( $(date +%s) + 900 ))
auditor_status=""
while (( $(date +%s) < deadline )); do
  auditor_status=$(curl -sf "${PAPERCLIP_URL}/api/companies/${CID}/issues" \
    | jq -r '.[] | select(.assignee=="conformance-auditor") | .status' | head -1)
  case "$auditor_status" in
    complete|complete-with-issues|cancelled|blocked) break ;;
  esac
  sleep 15
done

[[ "$auditor_status" == "complete" ]] || {
  echo "auditor final status: $auditor_status" >&2
  exit 1
}

verdict=$(curl -sf "${PAPERCLIP_URL}/api/companies/${CID}/issues" \
  | jq '.[] | select(.assignee=="conformance-auditor") | .comments[-1].body' -r)

echo "auditor verdict: $verdict"
jq -e '.artifacts[0] | .arch and .liveness and .catalog and .rollout' <<<"$verdict" >/dev/null

bash tests/smoke/test_health_endpoint.sh

echo "==> teardown"
make teardown
echo "E2E PASSED"
