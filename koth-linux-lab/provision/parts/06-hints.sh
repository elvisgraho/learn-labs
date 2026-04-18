#!/usr/bin/env bash
set -euo pipefail

cat > /home/player/README.txt <<'EOF'
=============================================================
  KING OF THE HILL — Player Guide
=============================================================

OBJECTIVE
  Get root. Write your name to /root/king.txt. Keep it there.
  Bots are active and will reclaim the file. The scoreboard
  at http://localhost:8080 tracks ticks held (1 tick = 15 s).

RECON — START HERE
  sudo -l                        # any root commands without password?
  find / -perm /4000 2>/dev/null # SUID binaries?
  cat /etc/cron.d/*              # cron jobs running as root?
  ls -la /opt/lab/               # what's in the lab directory?
  ps aux                         # what processes are running?
  who / w                        # anyone else logged in?
  tmux ls                        # any tmux sessions you can attach to?
  ls /tmp/                       # anything interesting? careful with scripts.

ESCALATE
  Three independent paths exist. Find at least one.

CLAIM THE HILL
  echo "YourName" > /root/king.txt

KEEPING IT
  The hard part. Bots fight back. Research:
    chattr +i / chattr -i        (immutable file flag)
    inotifywait                  (file-change events)
    /proc bind mounts            (hide your process)
    tmux session hijacking       (steal another user's shell)
    LD_PRELOAD hooks             (intercept library calls)
    pkill -t pts/X               (evict rival sessions)

HINTS
  - Some bots leave their tmux sessions exposed. Check `tmux ls`.
  - Bots write intel logs. Look in /tmp/. and /var/lib/koth/.
  - /tmp/linpeas.sh is on the box. Is it trustworthy? Read it first.
  - sentry locks king.txt with chattr. You need chattr -i before writing.
  - lurker watches /tmp for exploit scripts. Be fast, or hide your tools.
  - ghost hides via /proc bind mounts — check `mount | grep proc`.

=============================================================
EOF
chown player:player /home/player/README.txt
