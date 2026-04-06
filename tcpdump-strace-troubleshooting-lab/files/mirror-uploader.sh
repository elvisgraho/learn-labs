#!/usr/bin/env bash
set -euo pipefail

TOKEN_FILE="/opt/trouble-lab/busybox/secrets/mirror-api.token"
TARGET_URL="http://192.168.56.20:8081/mirror/upload"
INTERVAL=20

while true; do
  token="$(<"$TOKEN_FILE")"

  curl -fsS -m 3 \
    -H "Authorization: Bearer ${token}" \
    -H "X-Node: $(hostname)" \
    --data "job=mirror-uploader&state=ok" \
    "$TARGET_URL" \
    >/dev/null || true

  sleep "$INTERVAL"
done
