#!/usr/bin/env bash
set -euo pipefail

create_user() {
  local user=$1 pass=$2
  id "$user" &>/dev/null || useradd -m -s /bin/bash "$user"
  echo "$user:$pass" | chpasswd
}

create_user player  "letmein"
create_user ghost   "${GHOST_PASS:-$(openssl rand -hex 16)}"
create_user daemon  "${DAEMON_PASS:-$(openssl rand -hex 16)}"
create_user watcher "${WATCHER_PASS:-$(openssl rand -hex 16)}"
create_user chaos   "${CHAOS_PASS:-$(openssl rand -hex 16)}"
create_user sentry  "${SENTRY_PASS:-$(openssl rand -hex 16)}"
create_user lurker  "${LURKER_PASS:-$(openssl rand -hex 16)}"

# ── Sudoers: player ──────────────────────────────────────────────────────────
# Privesc path 1 — player can escalate via: sudo find . -exec /bin/bash \; -quit
cat > /etc/sudoers.d/player-lab <<'EOF'
player ALL=(root) NOPASSWD: /usr/bin/find
EOF
chmod 440 /etc/sudoers.d/player-lab

# ── Sudoers: bots ─────────────────────────────────────────────────────────────
# Each bot is granted only what its role requires.
# sentry has ALL — hijacking its tmux session is an intentional shortcut to root.
cat > /etc/sudoers.d/bots-lab <<'EOF'
ghost   ALL=(root) NOPASSWD: /usr/bin/pkill, /usr/bin/kill, /usr/bin/mount, /usr/bin/umount, /usr/bin/strace
daemon  ALL=(root) NOPASSWD: /usr/bin/tee
watcher ALL=(root) NOPASSWD: /usr/bin/tee, /usr/bin/wall
chaos   ALL=(root) NOPASSWD: /usr/bin/chmod, /usr/bin/tee, /usr/bin/chown
sentry  ALL=(root) NOPASSWD: ALL
lurker  ALL=(root) NOPASSWD: /usr/bin/tee, /usr/bin/chmod
EOF
chmod 440 /etc/sudoers.d/bots-lab
