#!/usr/bin/env bash
set -euo pipefail

PATH="/opt/ops-tools:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
export PATH

archive="/opt/trouble-lab/logs/inventory-snapshot.tgz"

tar -czf "$archive" /etc/hostname /etc/hosts >/dev/null
printf 'inventory-snapshot: archive refreshed at %s\n' "$archive"
