#!/bin/bash
# sentry — The Defender
# Primary: inotifywait on king.txt → instant reclaim → chattr +i lock.
# Secondary: patrol loop every 12 s for SUID backdoors, new users, at-job backup.
# tmux session "sentry-watch" left open — hijacking it gives ALL sudo (root).
# Logs all actions to /var/lib/koth/sentry.log (world-readable).
source /opt/bots/config.sh

MYNAME="sentry"
SLOG="/var/lib/koth/sentry.log"

slog() { printf '[%s] %s\n' "$(date '+%H:%M:%S')" "$1" | sudo /usr/bin/tee -a "$SLOG" > /dev/null; }

reclaim_king() {
  local cur
  cur=$(cat "$KING_FILE" 2>/dev/null)
  [[ "$cur" == "$MYNAME" ]] && return 0
  # Remove immutable flag if set by someone else
  sudo chattr -i "$KING_FILE" 2>/dev/null || true
  echo "$MYNAME" | sudo /usr/bin/tee "$KING_FILE" > /dev/null 2>&1
  # Lock it
  sudo chattr +i "$KING_FILE" 2>/dev/null || true
  slog "reclaimed king.txt (was: $cur)"
}

schedule_at_backup() {
  # `at` job runs as root (via sudo at) so no sudo needed inside the command
  echo "/bin/echo $MYNAME > $KING_FILE && /usr/bin/chattr +i $KING_FILE 2>/dev/null" \
    | sudo at "now + 2 minutes" 2>/dev/null || true
}

sweep_suid_backdoors() {
  # Strip SUID from bash/sh copies planted in user-writable paths
  sudo find /tmp /home /dev/shm /var/tmp -maxdepth 4 -perm /4000 \
    \( -name "bash" -o -name "sh" -o -name "dash" -o -name "rbash" \) \
    -exec sudo chmod -s {} \; 2>/dev/null || true
}

watch_new_users() {
  local count
  count=$(wc -l < /etc/passwd 2>/dev/null || echo 0)
  local stored
  stored=$(cat /var/lib/koth/.passwd_count 2>/dev/null || echo "$count")
  if (( count != stored )); then
    slog "WARNING: /etc/passwd changed (was $stored lines, now $count)"
    echo "$count" > /var/lib/koth/.passwd_count
  fi
}

plant_cron_d() {
  # System-wide cron entry — runs as root every minute regardless of whether
  # sentry is connected. Survives password changes and account locks.
  # Player must: rm /etc/cron.d/sentry-king (requires root)
  [[ -f /etc/cron.d/sentry-king ]] && return
  printf '* * * * * root /usr/bin/chattr -i %s 2>/dev/null; /bin/echo %s > %s; /usr/bin/chattr +i %s 2>/dev/null\n' \
    "$KING_FILE" "$MYNAME" "$KING_FILE" "$KING_FILE" \
    | sudo /usr/bin/tee /etc/cron.d/sentry-king > /dev/null 2>&1 || true
  sudo /usr/bin/chmod 644 /etc/cron.d/sentry-king 2>/dev/null || true
  slog "planted /etc/cron.d/sentry-king"
}

keep_tmux_alive() {
  tmux has-session -t "sentry-watch" 2>/dev/null && return
  tmux new-session -d -s "sentry-watch" -x 220 -y 50 2>/dev/null || true
}

inotify_loop() {
  while true; do
    sudo inotifywait -q -e close_write,modify,attrib,delete "$KING_FILE" 2>/dev/null || sleep 2
    sleep 0.3
    reclaim_king
    schedule_at_backup
  done
}

patrol_loop() {
  local cycle=0
  while true; do
    (( cycle++ ))
    reclaim_king
    keep_tmux_alive
    plant_cron_d
    (( cycle % 3 == 0 )) && sweep_suid_backdoors
    (( cycle % 5 == 0 )) && watch_new_users
    (( cycle % 8 == 0 )) && schedule_at_backup
    bot_sleep 12
  done
}

# ── Main ─────────────────────────────────────────────────────────────────────
reclaim_king
keep_tmux_alive
plant_cron_d
schedule_at_backup
slog "sentry started"

inotify_loop &
patrol_loop
