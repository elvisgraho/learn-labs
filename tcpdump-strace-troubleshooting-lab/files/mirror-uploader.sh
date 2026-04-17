#!/usr/bin/env bash
set -euo pipefail

TOKEN_FILE="/opt/trouble-lab/busybox/secrets/mirror-api.token"
CONFIG_FILE="/etc/default/mirror-uploader"

source "${CONFIG_FILE}"

while true; do
  token="$(<"$TOKEN_FILE")"
  node="$(hostname)"

  "${UPLOAD_HELPER}" "${TARGET_URL}" "${token}" "${node}" >/dev/null || true

  sleep "$INTERVAL"
done
