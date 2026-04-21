#!/usr/bin/env bash
# Create an Argo CD Application (idempotent).
set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 --name <app> --repo <url> --path <path> --dest-namespace <ns> [--revision HEAD]
EOF
  exit "${1:-0}"
}

NAME="" REPO="" APP_PATH="" NS="" REV="HEAD"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --name) NAME="$2"; shift 2 ;;
    --repo) REPO="$2"; shift 2 ;;
    --path) APP_PATH="$2"; shift 2 ;;
    --dest-namespace) NS="$2"; shift 2 ;;
    --revision) REV="$2"; shift 2 ;;
    --help|-h) usage 0 ;;
    *) echo "unknown arg: $1" >&2; usage 1 ;;
  esac
done
[[ -z "$NAME" || -z "$REPO" || -z "$APP_PATH" || -z "$NS" ]] && usage 1

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=_login.sh
source "${SCRIPT_DIR}/_login.sh"

if argocd app get "$NAME" >/dev/null 2>&1; then
  action="already-exists"
else
  argocd app create "$NAME" \
    --repo "$REPO" \
    --path "$APP_PATH" \
    --revision "$REV" \
    --dest-server https://kubernetes.default.svc \
    --dest-namespace "$NS" \
    --sync-policy automated --auto-prune --self-heal \
    --upsert >/dev/null
  action="created"
fi

info=$(argocd app get "$NAME" -o json)
jq -n \
  --arg ts "$(date -u +%FT%TZ)" \
  --arg action "$action" \
  --argjson app "$info" \
  '{ts:$ts, skill:"argocd-cli", op:"app_create", action:$action,
    name:$app.metadata.name, sync:$app.status.sync.status, health:$app.status.health.status}'
