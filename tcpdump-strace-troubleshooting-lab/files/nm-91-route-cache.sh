#!/usr/bin/env bash
set -euo pipefail

iface="${1:-}"
state="${2:-}"

if [[ "$iface" != "labdummy0" ]]; then
  exit 0
fi

if [[ "$state" != "up" ]]; then
  exit 0
fi

exec /usr/bin/systemd-run \
  --unit="nm-route-cache-${iface}" \
  --collect \
  --service-type=oneshot \
  /usr/local/libexec/route-cache-sync "$iface" "$state"
