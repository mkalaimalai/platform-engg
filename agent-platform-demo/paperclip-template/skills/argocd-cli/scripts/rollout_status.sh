#!/usr/bin/env bash
# Poll an Argo Rollout until terminal or timeout.
set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 --name <rollout> --namespace <ns> [--timeout 600]
EOF
  exit "${1:-0}"
}

NAME="" NS="" TIMEOUT=600
while [[ $# -gt 0 ]]; do
  case "$1" in
    --name) NAME="$2"; shift 2 ;;
    --namespace) NS="$2"; shift 2 ;;
    --timeout) TIMEOUT="$2"; shift 2 ;;
    --help|-h) usage 0 ;;
    *) echo "unknown arg: $1" >&2; usage 1 ;;
  esac
done
[[ -z "$NAME" || -z "$NS" ]] && usage 1

deadline=$(( $(date +%s) + TIMEOUT ))
phase="Unknown"
ready="false"

while (( $(date +%s) < deadline )); do
  data=$(kubectl argo rollouts get rollout "$NAME" -n "$NS" -o json 2>/dev/null || echo '{}')
  phase=$(jq -r '.status.phase // "Unknown"' <<<"$data")
  case "$phase" in
    Healthy) ready="true"; break ;;
    Degraded|Error) ready="false"; break ;;
  esac
  sleep 10
done

jq -n --arg ts "$(date -u +%FT%TZ)" --arg name "$NAME" --arg ns "$NS" \
      --arg phase "$phase" --argjson ready "$ready" \
  '{ts:$ts, skill:"argocd-cli", op:"rollout_status", name:$name, namespace:$ns, phase:$phase, ready:$ready}'
