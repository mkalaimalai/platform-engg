#!/usr/bin/env bash
# tofu init + plan; appends infracost breakdown if available.
set -euo pipefail

usage() { echo "Usage: $0 [--dir <path>]"; exit "${1:-0}"; }

DIR="."
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dir) DIR="$2"; shift 2 ;;
    --help|-h) usage 0 ;;
    *) echo "unknown arg: $1" >&2; usage 1 ;;
  esac
done

cd "$DIR"
tofu init -input=false >/tmp/tf-init.log 2>&1
tofu plan -out=tf.plan -input=false >/tmp/tf-plan.log 2>&1

changes=$(tofu show -json tf.plan \
  | jq '[.resource_changes[]?.change.actions[]?] | group_by(.) | map({(.[0]):length}) | add // {}')

cost_json="null"
if command -v infracost >/dev/null 2>&1; then
  cost_json=$(infracost breakdown --path tf.plan --format json 2>/dev/null \
    | jq '{monthly:.totalMonthlyCost, hourly:.totalHourlyCost}' || echo "null")
fi

jq -n --arg ts "$(date -u +%FT%TZ)" --argjson changes "$changes" --argjson cost "$cost_json" \
  '{ts:$ts, skill:"terraform-cli", op:"plan", changes:$changes, cost:$cost}'
