#!/usr/bin/env bash
# Ensure a GitHub repository exists (idempotent).
set -euo pipefail

usage() { echo "Usage: $0 --owner <owner> --name <repo>"; exit "${1:-0}"; }

OWNER="" NAME=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --owner) OWNER="$2"; shift 2 ;;
    --name) NAME="$2"; shift 2 ;;
    --help|-h) usage 0 ;;
    *) echo "unknown arg: $1" >&2; usage 1 ;;
  esac
done
[[ -z "$OWNER" || -z "$NAME" ]] && usage 1
: "${GH_TOKEN:?GH_TOKEN required}"

if gh repo view "${OWNER}/${NAME}" >/dev/null 2>&1; then
  action="exists"
else
  gh repo create "${OWNER}/${NAME}" --private --confirm >/dev/null
  action="created"
fi

info=$(gh repo view "${OWNER}/${NAME}" --json url,sshUrl,name)

jq -n --arg ts "$(date -u +%FT%TZ)" --arg action "$action" --argjson info "$info" \
  '{ts:$ts, skill:"github-cli", op:"repo_ensure", action:$action,
    clone_url:$info.url, ssh_url:$info.sshUrl, name:$info.name}'
