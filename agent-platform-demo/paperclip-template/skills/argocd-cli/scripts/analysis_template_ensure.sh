#!/usr/bin/env bash
# Apply argo-template/analysis-template.yaml in the target namespace (idempotent).
set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 --namespace <ns> [--file <analysis-template.yaml>]
EOF
  exit "${1:-0}"
}

NS=""
FILE="argo-template/analysis-template.yaml"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --namespace) NS="$2"; shift 2 ;;
    --file) FILE="$2"; shift 2 ;;
    --help|-h) usage 0 ;;
    *) echo "unknown arg: $1" >&2; usage 1 ;;
  esac
done
[[ -z "$NS" ]] && usage 1
[[ -f "$FILE" ]] || { echo "file not found: $FILE" >&2; exit 1; }

kubectl apply -n "$NS" -f "$FILE" >/dev/null
exists=$(kubectl get analysistemplate success-rate -n "$NS" -o jsonpath='{.metadata.name}' 2>/dev/null || echo "")

jq -n --arg ts "$(date -u +%FT%TZ)" --arg ns "$NS" --arg exists "$exists" \
  '{ts:$ts, skill:"argocd-cli", op:"analysis_template_ensure", namespace:$ns, name:$exists}'
