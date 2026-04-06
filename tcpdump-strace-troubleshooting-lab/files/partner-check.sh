#!/usr/bin/env bash
set -euo pipefail

CONFIG="/opt/trouble-lab/exercises/03-mtls/partner-check.env"

if [[ ! -f "$CONFIG" ]]; then
  echo "fatal: partner status check failed"
  exit 1
fi

source "$CONFIG"

err_file="$(mktemp /tmp/partner-check.XXXXXX.err)"
trap 'rm -f "$err_file"' EXIT

curl_args=(
  --silent
  --show-error
  --fail
  --cacert "$CA_CERT"
  --cert "$CLIENT_CERT"
  --key "$CLIENT_KEY"
  "https://${BACKEND_HOST}:${BACKEND_PORT}/status"
)

if ! response="$(curl "${curl_args[@]}" 2>"$err_file")"; then
  echo "fatal: partner status check failed"
  exit 2
fi

printf '%s\n' "$response"
