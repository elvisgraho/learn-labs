#!/usr/bin/env bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

apt-get update -qq
apt-get install -y --no-install-recommends \
  openssh-server curl wget vim nano tmux screen at \
  inotify-tools strace lsof netcat-openbsd socat \
  procps psmisc gcc make sqlite3 python3 attr \
  2>/dev/null

# Enable the `at` daemon used by sentry for backup reclaims
systemctl enable atd
systemctl start  atd

# SSH: password auth on, no direct root login
sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/'               /etc/ssh/sshd_config
systemctl restart ssh
