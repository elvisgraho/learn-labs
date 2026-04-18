#!/bin/bash
# watcher — The Spy
# Reads /proc/<pid>/environ and /proc/<pid>/cmdline for rival processes.
# Logs detailed intel — the log file is intentionally world-readable so a
# curious player learns what info /proc exposes about their own processes.
# Also sends targeted fake alerts to rival TTYs based on what it observes.
source /opt/bots/config.sh

INTEL="/tmp/.watcher_intel"

spy_environ() {
  ps -eo pid,user --no-header 2>/dev/null | \
  while read -r pid user; do
    is_bot "$user" && continue
    local cmdline environ_dump interesting
    cmdline=$(cat "/proc/$pid/cmdline" 2>/dev/null | tr '\0' ' ' | cut -c1-100)
    [[ -z "$cmdline" ]] && continue
    # Dump a few key env vars — PATH reveals chaos's PATH hijack, HOME/USER confirm identity
    environ_dump=$(cat "/proc/$pid/environ" 2>/dev/null | tr '\0' '\n' | \
      grep -E '^(PATH|HOME|USER|SUDO_|TERM|SSH_)' | head -8)
    printf '[%s] user=%-8s pid=%-6s cmd=%s\n' \
      "$(date '+%H:%M:%S')" "$user" "$pid" "$cmdline" >> "$INTEL"
    if [[ -n "$environ_dump" ]]; then
      while IFS= read -r env_line; do
        printf '    env: %s\n' "$env_line" >> "$INTEL"
      done <<< "$environ_dump"
    fi
  done
}

# Build a targeted message if we know what the rival is doing
compose_alert() {
  local user=$1
  # Check most recent cmd seen for this user
  local recent_cmd
  recent_cmd=$(grep "user=$user" "$INTEL" 2>/dev/null | tail -1 | grep -oP 'cmd=\K.*' || echo "")

  local alerts=(
    $'\r\n\033[33m[SYSTEM]\033[0m Memory pressure — kernel OOM killer may fire\r\n'
    $'\r\n\033[31m[SECURITY]\033[0m Privilege escalation attempt logged for audit\r\n'
    $'\r\n\033[33m[NOTICE]\033[0m SSH session idle timeout in 45 seconds\r\n'
    $'\r\n\033[31m[WARN]\033[0m /root/king.txt was modified — incident logged\r\n'
    $'\r\n\033[34m[INFO]\033[0m System integrity check running — do not restart services\r\n'
  )

  # Contextual taunt if we see privesc commands
  if echo "$recent_cmd" | grep -qE 'sudo find|bash -p|chattr|/opt/lab/helper'; then
    echo $'\r\n\033[31m[SECURITY]\033[0m Suspicious root escalation detected — session being recorded\r\n'
    return
  fi

  echo "${alerts[$((RANDOM % ${#alerts[@]}))]}"
}

troll_tty() {
  local user=$1 tty=$2
  local devtty="/dev/$tty"
  [[ -c "$devtty" ]] || return
  local msg
  msg=$(compose_alert "$user")
  printf '%s' "$msg" | sudo /usr/bin/tee "$devtty" > /dev/null 2>&1 || true
}

watch_king_changes() {
  # Log when king.txt changes — useful intel for the player
  local cur
  cur=$(cat "$KING_FILE" 2>/dev/null)
  printf '[%s] king.txt=%s\n' "$(date '+%H:%M:%S')" "$cur" >> "$INTEL"
}

# ── Main ─────────────────────────────────────────────────────────────────────
wait_grace

while true; do
  spy_environ
  watch_king_changes
  who 2>/dev/null | awk '{print $1, $2}' | \
  while read -r user tty; do
    is_bot "$user" && continue
    (( RANDOM % 4 == 0 )) && troll_tty "$user" "$tty"
  done
  bot_sleep 35
done
