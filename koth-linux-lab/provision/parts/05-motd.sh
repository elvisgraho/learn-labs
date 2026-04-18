#!/usr/bin/env bash
set -euo pipefail

# Silence Ubuntu's dynamic MOTD generators
chmod -x /etc/update-motd.d/* 2>/dev/null || true

cat > /etc/motd <<'MOTD'

  ██╗  ██╗ ██████╗ ████████╗██╗  ██╗
  ██║ ██╔╝██╔═══██╗╚══██╔══╝██║  ██║
  █████╔╝ ██║   ██║   ██║   ███████║
  ██╔═██╗ ██║   ██║   ██║   ██╔══██║
  ██║  ██╗╚██████╔╝   ██║   ██║  ██║
  ╚═╝  ╚═╝ ╚═════╝    ╚═╝   ╚═╝  ╚═╝
         K I N G   O F   T H E   H I L L

  Get root. Write your name to /root/king.txt. Keep it there.
  Bots are active. They will fight back.

MOTD

# Dynamic prompt banner: show current king on every login
cat > /etc/profile.d/koth-banner.sh <<'EOF'
king=$(cat /root/king.txt 2>/dev/null || echo "nobody")
printf '\033[1;33m  Current King: %s\033[0m\n\n' "$king"
EOF
chmod +x /etc/profile.d/koth-banner.sh
