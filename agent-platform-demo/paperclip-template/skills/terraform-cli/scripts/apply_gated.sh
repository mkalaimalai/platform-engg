#!/usr/bin/env bash
# tofu apply gated by Paperclip approval token for prod.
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

TF_ENV="${TF_ENV:-non-prod}"
if [[ "$TF_ENV" == "prod" && -z "${PAPERCLIP_APPROVAL_TOKEN:-}" ]]; then
  jq -n --arg ts "$(date -u +%FT%TZ)" \
    '{ts:$ts, skill:"terraform-cli", op:"apply", status:"blocked",
      reason:"prod apply requires PAPERCLIP_APPROVAL_TOKEN"}'
  exit 1
fi

cd "$DIR"
[[ -f tf.plan ]] || { echo "tf.plan missing — run plan first" >&2; exit 1; }

tofu apply -auto-approve -input=false tf.plan >/tmp/tf-apply.log 2>&1
outputs=$(tofu output -json)

jq -n --arg ts "$(date -u +%FT%TZ)" --arg env "$TF_ENV" --argjson outputs "$outputs" \
  '{ts:$ts, skill:"terraform-cli", op:"apply", status:"applied", env:$env, outputs:$outputs}'
