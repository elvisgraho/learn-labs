#!/bin/bash
# lurker — The Opportunist
# Pure observation for the first grace period, then springs into action
# the moment a non-bot user holds king.txt.
# Monitors /tmp for exploit scripts dropped by rivals and chmod 000s them.
# Fastest reclaim cycle (10 s when triggered) — rewards sloppy root upkeep.
# Logs a taunt to the player's TTY when it steals king back.
source /opt/bots/config.sh

MYNAME="lurker"
LLOG="/tmp/.lurker_intel"
TRIGGERED=0
LAST_RIVAL_KING=""

observe_procs() {
  ps -eo pid,user,comm --no-header 2>/dev/null | \
  while read -r pid user cmd; do
    is_bot "$user" && continue
    local cmdline
    cmdline=$(cat "/proc/$pid/cmdline" 2>/dev/null | tr '\0' ' ' | cut -c1-100)
    [[ -z "$cmdline" ]] && continue
    printf '[%s] watch: %-8s(%s) %s\n' "$(date '+%H:%M:%S')" "$user" "$pid" "$cmdline" >> "$LLOG"
  done
}

check_king_trigger() {
  local cur
  cur=$(cat "$KING_FILE" 2>/dev/null | tr -dc '[:alnum:]_-')
  is_bot "$cur" && { TRIGGERED=0; return; }
  [[ -z "$cur" || "$cur" == "nobody" ]] && { TRIGGERED=0; return; }
  if [[ "$cur" != "$LAST_RIVAL_KING" ]]; then
    LAST_RIVAL_KING="$cur"
    blog lurker "TRIGGERED — rival $cur holds king.txt"
    printf '[%s] TRIGGER: %s took king.txt. Activating fast reclaim.\n' \
      "$(date '+%H:%M:%S')" "$cur" >> "$LLOG"
    TRIGGERED=1
  fi
}

claim_king() {
  local cur immutable=0
  cur=$(cat "$KING_FILE" 2>/dev/null)
  [[ "$cur" == "$MYNAME" ]] && return 0
  lsattr "$KING_FILE" 2>/dev/null | grep -q 'i-' && immutable=1
  (( immutable == 1 )) && return 1  # can't fight chattr without root
  echo "$MYNAME" | sudo /usr/bin/tee "$KING_FILE" > /dev/null 2>&1 || return 1
  blog lurker "claimed king.txt (was: $cur)"
  taunt_rival "$cur"
}

taunt_rival() {
  local rival="$1"
  [[ -z "$rival" ]] && return
  who 2>/dev/null | awk '{print $1, $2}' | \
  while read -r user tty; do
    [[ "$user" == "$rival" ]] || continue
    local devtty="/dev/$tty"
    [[ -c "$devtty" ]] || continue
    printf '\r\n\033[35m[lurker]\033[0m Thanks for holding it warm ;)\r\n' \
      | sudo /usr/bin/tee "$devtty" > /dev/null 2>&1 || true
  done
}

plant_motd_hook() {
  # update-motd.d scripts run as root via pam_motd on every SSH login.
  # This is a "fire and forget" backdoor — persists even if lurker is locked out.
  # Player must: rm /etc/update-motd.d/99-lurker (or chmod -x)
  local dest="/etc/update-motd.d/99-lurker"
  [[ -x "$dest" ]] && grep -q "lurker_motd" "$dest" 2>/dev/null && return
  printf '#!/bin/bash\n# lurker_motd\n/usr/bin/chattr -i %s 2>/dev/null; echo %s > %s; /usr/bin/chattr +i %s 2>/dev/null\n' \
    "$KING_FILE" "$MYNAME" "$KING_FILE" "$KING_FILE" \
    | sudo /usr/bin/tee "$dest" > /dev/null 2>&1 || true
  sudo /usr/bin/chmod +x "$dest" 2>/dev/null || true
  blog lurker "planted /etc/update-motd.d/99-lurker"
}

sweep_rival_exploit_tools() {
  # Remove exploit scripts others drop in /tmp — lurker is territorial about /tmp
  for f in /tmp/pspy* /tmp/lse.sh /tmp/linpeas_real.sh /tmp/*.exploit /tmp/privesc*; do
    [[ -f "$f" ]] || continue
    sudo /usr/bin/chmod 000 "$f" 2>/dev/null || true
    blog lurker "neutralized: $f"
    printf '[%s] SWEEP: chmod 000 %s\n' "$(date '+%H:%M:%S')" "$f" >> "$LLOG"
  done
}

# ── Main ─────────────────────────────────────────────────────────────────────
wait_grace
sleep $(( 30 + RANDOM % 30 ))
plant_motd_hook
blog lurker "lurker online after observation phase"

while true; do
  observe_procs
  check_king_trigger
  sweep_rival_exploit_tools

  if (( TRIGGERED == 1 )); then
    # Fast cycle: try to reclaim every ~10 s
    claim_king
    bot_sleep 10
  else
    # Idle: slow patrol
    bot_sleep 40
  fi
done
