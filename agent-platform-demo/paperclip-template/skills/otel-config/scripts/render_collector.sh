#!/usr/bin/env bash
# Render the OTel Collector YAML for a service via envsubst.
set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 --service-name <name> [--loki-url http://localhost:3100] \\
          [--prometheus-url http://localhost:9090] [--out <path>]
Env: AWS_ENDPOINT_URL, LOG_GROUP_NAME
EOF
  exit "${1:-0}"
}

SERVICE_NAME=""
LOKI_URL="http://localhost:3100"
PROMETHEUS_URL="http://localhost:9090"
OUT=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --service-name) SERVICE_NAME="$2"; shift 2 ;;
    --loki-url) LOKI_URL="$2"; shift 2 ;;
    --prometheus-url) PROMETHEUS_URL="$2"; shift 2 ;;
    --out) OUT="$2"; shift 2 ;;
    --help|-h) usage 0 ;;
    *) echo "unknown arg: $1" >&2; usage 1 ;;
  esac
done
[[ -z "$SERVICE_NAME" ]] && usage 1

export SERVICE_NAME LOKI_URL PROMETHEUS_URL
export AWS_ENDPOINT_URL="${AWS_ENDPOINT_URL:-http://localhost:4566}"
export LOG_GROUP_NAME="${LOG_GROUP_NAME:-/local/${SERVICE_NAME}}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMPL="${SCRIPT_DIR}/../templates/collector.yaml.tmpl"
[[ -f "$TMPL" ]] || { echo "template not found: $TMPL" >&2; exit 1; }

OUT="${OUT:-demo-output/${SERVICE_NAME}/observability/otel-collector.yaml}"
mkdir -p "$(dirname "$OUT")"
envsubst <"$TMPL" >"$OUT"

jq -n --arg ts "$(date -u +%FT%TZ)" --arg out "$OUT" --arg svc "$SERVICE_NAME" \
  '{ts:$ts, skill:"otel-config", op:"render_collector", service:$svc, output_path:$out}'
