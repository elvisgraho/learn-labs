#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y build-essential curl jq tcpdump openssl net-tools iproute2 socat openssh-client

bash /vagrant/scripts/ensure-lab-pki.sh

mkdir -p \
  /opt/trouble-lab/bin \
  /opt/trouble-lab/exercises/03-mtls \
  /opt/trouble-lab/exercises/04-forensics \
  /opt/trouble-lab/exercises/07-tunnel \
  /opt/trouble-lab/exercises/10-path \
  /opt/trouble-lab/exercises/11-preload \
  /opt/trouble-lab/exercises/12-attach-token \
  /opt/trouble-lab/exercises/13-attach-read \
  /opt/trouble-lab/exercises/14-ssh-tunnel \
  /opt/trouble-lab/pki \
  /opt/trouble-lab/busybox/lib \
  /opt/trouble-lab/busybox/notes \
  /opt/trouble-lab/busybox/ssh \
  /opt/trouble-lab/busybox/secrets \
  /opt/trouble-lab/logs \
  /opt/ops-tools

install -m 0755 /vagrant/files/partner-check.sh /opt/trouble-lab/bin/partner-check
install -m 0644 /vagrant/files/partner-check.env /opt/trouble-lab/exercises/03-mtls/partner-check.env
install -m 0644 /vagrant/files/partner-cutover-note.txt /opt/trouble-lab/exercises/03-mtls/service-note.txt
install -m 0644 /vagrant/exercises/03-mtls-failure.md /opt/trouble-lab/exercises/03-mtls/README.md
install -m 0644 /vagrant/exercises/04-busybox-forensics.md /opt/trouble-lab/exercises/04-forensics/README.md
install -m 0644 /vagrant/exercises/07-suspicious-relay-tunnel.md /opt/trouble-lab/exercises/07-tunnel/README.md
install -m 0644 /vagrant/exercises/10-path-hijack-shadowed-archiver.md /opt/trouble-lab/exercises/10-path/README.md
install -m 0644 /vagrant/exercises/11-ld-preload-persistence.md /opt/trouble-lab/exercises/11-preload/README.md
install -m 0644 /vagrant/exercises/12-attach-running-token-harvest.md /opt/trouble-lab/exercises/12-attach-token/README.md
install -m 0644 /vagrant/exercises/13-attach-running-secret-read.md /opt/trouble-lab/exercises/13-attach-read/README.md
install -m 0644 /vagrant/exercises/14-ssh-local-forward-breakage.md /opt/trouble-lab/exercises/14-ssh-tunnel/README.md
install -m 0644 /vagrant/files/ops-ticket.txt /opt/trouble-lab/busybox/notes/ops-ticket.txt
install -m 0644 /vagrant/files/relay-note.txt /opt/trouble-lab/busybox/notes/relay-note.txt
install -m 0644 /vagrant/files/path-risk-note.txt /opt/trouble-lab/exercises/10-path/maintenance-note.txt
install -m 0644 /vagrant/files/preload-note.txt /opt/trouble-lab/exercises/11-preload/ops-note.txt
install -m 0644 /vagrant/files/mirror-uploader-note.txt /opt/trouble-lab/exercises/12-attach-token/ops-note.txt
install -m 0644 /vagrant/files/backup-agent-note.txt /opt/trouble-lab/exercises/13-attach-read/ops-note.txt
install -m 0644 /vagrant/files/backend-admin-note.txt /opt/trouble-lab/exercises/14-ssh-tunnel/ops-note.txt
install -m 0644 /vagrant/.lab-generated/pki/ca.crt /opt/trouble-lab/pki/ca.crt
install -m 0600 /vagrant/.lab-generated/pki/client.key /opt/trouble-lab/pki/client.key
install -m 0644 /vagrant/.lab-generated/pki/client.crt /opt/trouble-lab/pki/client.crt
install -m 0755 /vagrant/files/cache-sync.sh /usr/local/bin/.cache-sync
install -m 0755 /vagrant/files/inventory-snapshot.sh /usr/local/sbin/inventory-snapshot
install -m 0755 /vagrant/files/mirror-uploader.sh /usr/local/sbin/mirror-uploader
install -m 0755 /vagrant/files/tar-shadow /opt/ops-tools/tar
install -m 0755 /vagrant/scripts/labctl.sh /usr/local/bin/labctl
install -m 0600 /vagrant/files/tunnel_id_ed25519 /opt/trouble-lab/busybox/ssh/tunnel_id_ed25519
install -m 0644 /vagrant/files/tunnel_id_ed25519.pub /opt/trouble-lab/busybox/ssh/tunnel_id_ed25519.pub
gcc -g -O0 -Wall -o /opt/trouble-lab/bin/support-report /vagrant/src/support-report.c
gcc -g -O0 -Wall -o /opt/trouble-lab/bin/backup-agent /vagrant/src/backup-agent.c
gcc -g -O0 -Wall -fPIC -shared -o /opt/trouble-lab/busybox/lib/libsessiontap.so /vagrant/src/libsessiontap.c
install -m 0600 /vagrant/files/mirror-api.token /opt/trouble-lab/busybox/secrets/mirror-api.token
install -m 0600 /vagrant/files/object-store-creds.env /opt/trouble-lab/busybox/secrets/object-store.env

groupadd -f opsmaint
usermod -a -G opsmaint vagrant
chgrp opsmaint /opt/ops-tools
chmod 0775 /opt/ops-tools
chmod 0700 /opt/trouble-lab/busybox/secrets
chown root:root /opt/trouble-lab/busybox/secrets/mirror-api.token
chown root:root /opt/trouble-lab/busybox/secrets/object-store.env

cat >/etc/systemd/system/syscache-refresh.service <<'EOF'
[Unit]
Description=System Cache Refresh
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/local/bin/.cache-sync
EOF

cat >/etc/systemd/system/syscache-refresh.timer <<'EOF'
[Unit]
Description=Periodic system cache refresh

[Timer]
OnBootSec=2min
OnUnitActiveSec=3min
Unit=syscache-refresh.service

[Install]
WantedBy=timers.target
EOF

cat >/etc/systemd/system/metrics-bridge.service <<'EOF'
[Unit]
Description=Metrics Compatibility Bridge
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/bin/socat TCP-LISTEN:19000,reuseaddr,fork,bind=0.0.0.0 TCP:192.168.56.20:8443
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF

cat >/etc/systemd/system/inventory-snapshot.service <<'EOF'
[Unit]
Description=Inventory Snapshot Maintenance Job
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/inventory-snapshot
EOF

cat >/etc/systemd/system/support-report.service <<'EOF'
[Unit]
Description=Support Report Helper
After=network.target

[Service]
Type=oneshot
Environment=LD_PRELOAD=/opt/trouble-lab/busybox/lib/libsessiontap.so
ExecStart=/opt/trouble-lab/bin/support-report
EOF

cat >/etc/systemd/system/mirror-uploader.service <<'EOF'
[Unit]
Description=Mirror Uploader Loop
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/local/sbin/mirror-uploader
Restart=always
RestartSec=2
EOF

cat >/etc/systemd/system/backup-agent.service <<'EOF'
[Unit]
Description=Backup Agent Credential Refresh Loop
After=network.target

[Service]
Type=simple
ExecStart=/opt/trouble-lab/bin/backup-agent
Restart=always
RestartSec=2
EOF

cat >/etc/systemd/system/backend-admin-tunnel.service <<'EOF'
[Unit]
Description=Backend Admin SSH Tunnel
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/bin/ssh -NT \
  -o ExitOnForwardFailure=yes \
  -o ServerAliveInterval=30 \
  -o ServerAliveCountMax=3 \
  -o StrictHostKeyChecking=no \
  -o UserKnownHostsFile=/dev/null \
  -i /opt/trouble-lab/busybox/ssh/tunnel_id_ed25519 \
  -L 127.0.0.1:16443:127.0.0.1:9550 \
  vagrant@192.168.56.20
Restart=always
RestartSec=2
EOF

systemctl daemon-reload
systemctl enable --now syscache-refresh.timer
systemctl enable --now metrics-bridge.service
systemctl enable --now mirror-uploader.service backup-agent.service
systemctl enable --now backend-admin-tunnel.service
if ! systemctl start syscache-refresh.service; then
  echo "initial syscache-refresh run failed; timer remains installed for later investigation" >&2
fi

echo "192.168.56.20 backend" >> /etc/hosts
