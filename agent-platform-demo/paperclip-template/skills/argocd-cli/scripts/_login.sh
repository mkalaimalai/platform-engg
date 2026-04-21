#!/usr/bin/env bash
# Shared idempotent argocd login. sourced by siblings.
set -euo pipefail
: "${ARGOCD_URL:?ARGOCD_URL required}"
: "${ARGOCD_USERNAME:?ARGOCD_USERNAME required}"
: "${ARGOCD_PASSWORD:?ARGOCD_PASSWORD required}"
argocd login "${ARGOCD_URL#https://}" \
  --username "$ARGOCD_USERNAME" \
  --password "$ARGOCD_PASSWORD" \
  --insecure --grpc-web >/dev/null 2>&1 || true
