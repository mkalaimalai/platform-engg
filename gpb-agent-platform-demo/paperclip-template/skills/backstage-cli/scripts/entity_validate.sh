#!/usr/bin/env bash
# Validate a Backstage entity YAML via the official backstage-cli.
set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 --file <entity-yaml>
EOF
  exit "${1:-0}"
}

FILE=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --file) FILE="$2"; shift 2 ;;
    --help|-h) usage 0 ;;
    *) echo "unknown arg: $1" >&2; usage 1 ;;
  esac
done

[[ -z "$FILE" ]] && { echo "missing --file" >&2; usage 1; }
[[ -f "$FILE" ]] || { echo "file not found: $FILE" >&2; exit 1; }

if npx --yes @backstage/cli@latest config:check --config "$FILE" >/tmp/bs-validate.log 2>&1; then
  status="valid"; rc=0
else
  status="invalid"; rc=1
fi

jq -n --arg ts "$(date -u +%FT%TZ)" --arg file "$FILE" --arg status "$status" \
  '{ts:$ts, skill:"backstage-cli", op:"validate", file:$file, status:$status}'
exit "$rc"
