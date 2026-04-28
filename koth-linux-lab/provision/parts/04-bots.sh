#!/usr/bin/env bash
set -euo pipefail

SLEEP_MULT="${SLEEP_MULT:-1}"
GRACE_PERIOD="${GRACE_PERIOD:-120}"
ENABLED_BOTS="${ENABLED_BOTS:-ghost,daemon,watcher,chaos,sentry,lurker}"

mkdir -p /opt/bots /var/lib/koth

# Record lab start time so bots can honour the grace period
date +%s > /var/lib/koth/lab_start

# Shared log all bot users can append to
touch /var/lib/koth/bot.log
chmod 666 /var/lib/koth/bot.log

# ── Install bot scripts from the file provisioner upload ─────────────────────
# Vagrant's file provisioner copies provision/bots/ to /tmp/koth_bots/.
# Depending on whether that path pre-existed the directory may land one level
# deeper (/tmp/koth_bots/bots/). Handle both.
SRC="/tmp/koth_bots"
[[ -d "$SRC/bots" ]] && SRC="$SRC/bots"
for script in ghost daemon watcher chaos sentry lurker; do
  if [[ -f "$SRC/${script}.sh" ]]; then
    cp "$SRC/${script}.sh" "/opt/bots/${script}.sh"
  fi
done

# ── Write shared config sourced by every bot ─────────────────────────────────
cat > /opt/bots/config.sh <<CONF
#!/bin/bash
# Written by provisioner — do not edit manually
SLEEP_MULT=${SLEEP_MULT}
GRACE_PERIOD=${GRACE_PERIOD}
KING_FILE="/root/king.txt"
BOT_LOG="/var/lib/koth/bot.log"
BOT_USERS="ghost daemon watcher chaos sentry lurker vagrant root"

bot_sleep() {
  local base=\$1 actual
  if (( SLEEP_MULT == 0 )); then
    actual=5                              # hard mode: always minimum 5 s
  else
    actual=\$(( base * SLEEP_MULT ))
    (( actual < 5 )) && actual=5
  fi
  sleep "\$actual"
}

wait_grace() {
  local start elapsed
  start=\$(cat /var/lib/koth/lab_start 2>/dev/null || echo 0)
  elapsed=\$(( \$(date +%s) - start ))
  if (( elapsed < GRACE_PERIOD )); then
    sleep \$(( GRACE_PERIOD - elapsed ))
  fi
}

is_bot() {
  local u
  for u in \$BOT_USERS; do [[ "\$1" == "\$u" ]] && return 0; done
  return 1
}

blog() { echo "[\$(date '+%H:%M:%S')] [\$1] \$2" >> "\$BOT_LOG"; }
CONF

chmod 644 /opt/bots/config.sh
chmod 750 /opt/bots/*.sh
chown ghost:ghost     /opt/bots/ghost.sh
chown daemon:daemon   /opt/bots/daemon.sh
chown watcher:watcher /opt/bots/watcher.sh
chown chaos:chaos     /opt/bots/chaos.sh
chown sentry:sentry   /opt/bots/sentry.sh
chown lurker:lurker   /opt/bots/lurker.sh

# ── SSH: bot users authenticate with passwords only, keys disabled ────────────
# PubkeyAuthentication no means planting authorized_keys does nothing.
# Passwords live on bot-vm (unreachable from hill) so players can't steal them.
grep -q "Match User ghost" /etc/ssh/sshd_config || cat >> /etc/ssh/sshd_config <<'EOF'

Match User ghost,daemon,watcher,chaos,sentry,lurker
    PasswordAuthentication yes
    PubkeyAuthentication no
    AllowTcpForwarding no
    X11Forwarding no
EOF

systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null || true
