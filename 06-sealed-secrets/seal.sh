#!/usr/bin/env bash
# Prints a SealedSecret built from an env file. No plaintext manifest is written to disk.
# Extra arguments go to kubeseal, for example: --cert public-cert.pem (works offline).
set -euo pipefail

env_file=${1:?usage: seal.sh <env-file> [kubeseal options]}
shift

kubectl create secret generic "${SECRET_NAME:-demo-app}" \
  --namespace "${NAMESPACE:-secrets-demo}" \
  --from-env-file="$env_file" \
  --dry-run=client -o yaml |
  kubeseal --format yaml "$@"
