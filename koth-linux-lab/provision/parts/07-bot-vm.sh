#!/usr/bin/env bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

HILL_IP="${HILL_IP:-192.168.57.10}"
ENABLED_BOTS="${ENABLED_BOTS:-ghost,daemon,watcher,chaos,sentry,lurker}"

declare -A BOT_PASS=(
  [ghost]="${GHOST_PASS:-}"
  [daemon]="${DAEMON_PASS:-}"
  [watcher]="${WATCHER_PASS:-}"
  [chaos]="${CHAOS_PASS:-}"
  [sentry]="${SENTRY_PASS:-}"
  [lurker]="${LURKER_PASS:-}"
)

apt-get update -qq
apt-get install -y --no-install-recommends sshpass openssh-client 2>/dev/null

mkdir -p /opt/bot-launchers

IFS=',' read -ra BOTS <<< "$ENABLED_BOTS"
for bot in "${BOTS[@]}"; do
  pass="${BOT_PASS[$bot]:-}"
  if [[ -z "$pass" ]]; then
    echo "WARNING: no password for $bot — skipping"
    continue
  fi

  # -T: no PTY allocation. Without a PTY, bash runs non-interactively and will
  # NOT source /etc/bash.bashrc — daemon's bashrc hook is meant for player
  # logins only, not bot reconnects. All bot operations work headless:
  # tmux new-session -d is detached, inotifywait is headless, sudo NOPASSWD.
  #
  # Pre-flight cleanup kills orphaned processes from the previous session
  # (sentry's inotify_loop & can outlive its parent when bash has no PTY and
  # therefore does not propagate SIGHUP to background jobs on session close).
  # This simulates a real player cleaning up stale processes on reconnect.
  cat > "/opt/bot-launchers/${bot}.sh" <<LAUNCHER
#!/bin/bash
HILL="${HILL_IP}"
PASS="${pass}"

ssh_opts=(
  -T
  -o StrictHostKeyChecking=no
  -o PasswordAuthentication=yes
  -o PubkeyAuthentication=no
  -o ConnectTimeout=15
  -o ServerAliveInterval=30
  -o ServerAliveCountMax=3
)

while true; do
  sshpass -p "\$PASS" ssh "\${ssh_opts[@]}" "${bot}@\${HILL}" \
    "pkill -9 -u ${bot} inotifywait 2>/dev/null; pkill -9 -u ${bot} -f /opt/bots/${bot}.sh 2>/dev/null; sleep 0.5; exec bash --norc --noprofile /opt/bots/${bot}.sh" \
    2>/dev/null
  sleep 10
done
LAUNCHER

  chmod 700 "/opt/bot-launchers/${bot}.sh"

  cat > "/etc/systemd/system/bot-${bot}.service" <<SVCEOF
[Unit]
Description=KoTH Bot Launcher: ${bot}
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/bin/bash /opt/bot-launchers/${bot}.sh
Restart=always
RestartSec=10
StandardOutput=null
StandardError=null

[Install]
WantedBy=multi-user.target
SVCEOF
done

systemctl daemon-reload

for bot in "${BOTS[@]}"; do
  [[ -f "/opt/bot-launchers/${bot}.sh" ]] || continue
  systemctl enable "bot-${bot}.service"
  systemctl start  "bot-${bot}.service"
done
