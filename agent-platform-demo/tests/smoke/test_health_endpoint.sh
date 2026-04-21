#!/usr/bin/env bash
# Smoke test: /health via the k3d LoadBalancer on port 8080.
set -euo pipefail

URL="${HEALTH_URL:-http://localhost:8080/health}"

for i in $(seq 1 30); do
  if body=$(curl -sf "$URL"); then
    if grep -q '"status":"ok"' <<<"$body"; then
      echo "health OK: $body"
      exit 0
    fi
  fi
  sleep 10
done

echo "health endpoint never returned 200/ok" >&2
exit 1
