#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y build-essential gdb curl jq tcpdump strace python3 python3-pip ca-certificates git cmake clang libelf-dev zlib1g-dev dnsutils wireguard-tools

bash /vagrant/scripts/ensure-lab-vpn-keys.sh

mkdir -p \
  /opt/trouble-lab/bin \
  /opt/trouble-lab/exercises/01-network \
  /opt/trouble-lab/exercises/02-crash/jobs \
  /opt/trouble-lab/exercises/05-udp \
  /opt/trouble-lab/exercises/06-auth \
  /opt/trouble-lab/exercises/08-dns \
  /opt/trouble-lab/exercises/09-exec \
  /opt/trouble-lab/exercises/15-vpn \
  /opt/trouble-lab/tools/releases/v2.4.9/bin \
  /opt/trouble-lab/logs

gcc -g -O0 -Wall -o /opt/trouble-lab/bin/order-sync /vagrant/src/order-sync.c
gcc -g -O0 -Wall -o /opt/trouble-lab/bin/render-pipeline /vagrant/src/render-pipeline.c
gcc -g -O0 -Wall -o /opt/trouble-lab/bin/telemetry-probe /vagrant/src/telemetry-probe.c
gcc -g -O0 -Wall -o /opt/trouble-lab/bin/artifact-puller /vagrant/src/artifact-puller.c
gcc -g -O0 -Wall -o /opt/trouble-lab/bin/repo-health /vagrant/src/repo-health.c
gcc -g -O0 -Wall -o /opt/trouble-lab/bin/release-auditor /vagrant/src/release-auditor.c

cp /vagrant/files/order-sync.env /opt/trouble-lab/exercises/01-network/order-sync.env
cp /vagrant/files/order-sync-notes.txt /opt/trouble-lab/exercises/01-network/ops-note.txt
cp /vagrant/files/good-job.txt /opt/trouble-lab/exercises/02-crash/jobs/good-job.txt
cp /vagrant/files/bad-job.txt /opt/trouble-lab/exercises/02-crash/jobs/bad-job.txt
cp /vagrant/files/telemetry-probe.env /opt/trouble-lab/exercises/05-udp/telemetry-probe.env
cp /vagrant/files/telemetry-cutover-note.txt /opt/trouble-lab/exercises/05-udp/deployment-note.txt
cp /vagrant/files/artifact-puller.conf /opt/trouble-lab/exercises/06-auth/artifact-puller.conf
cp /vagrant/files/resolver-note.txt /opt/trouble-lab/exercises/08-dns/resolver-note.txt
cp /vagrant/files/release-auditor.conf /opt/trouble-lab/exercises/09-exec/release-auditor.conf
cp /vagrant/files/release-manifest.json /opt/trouble-lab/exercises/09-exec/release-manifest.json
cp /vagrant/files/wg-peer-note.txt /opt/trouble-lab/exercises/15-vpn/peer-note.txt
install -m 0755 /vagrant/files/manifest-lint /opt/trouble-lab/tools/releases/v2.4.9/bin/manifest-lint
install -m 0600 /vagrant/files/repo-token.txt /opt/trouble-lab/exercises/06-auth/repo-token.txt
cp /vagrant/exercises/01-network-timeout.md /opt/trouble-lab/exercises/01-network/README.md
cp /vagrant/exercises/02-crash-triage.md /opt/trouble-lab/exercises/02-crash/README.md
cp /vagrant/exercises/05-udp-telemetry.md /opt/trouble-lab/exercises/05-udp/README.md
cp /vagrant/exercises/06-strace-permissions.md /opt/trouble-lab/exercises/06-auth/README.md
cp /vagrant/exercises/08-dns-resolver-drift.md /opt/trouble-lab/exercises/08-dns/README.md
cp /vagrant/exercises/09-strace-helper-exec.md /opt/trouble-lab/exercises/09-exec/README.md
cp /vagrant/exercises/15-wireguard-endpoint-drift.md /opt/trouble-lab/exercises/15-vpn/README.md
cp /vagrant/scripts/labctl.sh /usr/local/bin/labctl
chmod 755 /usr/local/bin/labctl

chown root:root /opt/trouble-lab/exercises/06-auth/repo-token.txt
chmod 0600 /opt/trouble-lab/exercises/06-auth/repo-token.txt

chown -R vagrant:vagrant /opt/trouble-lab
chown root:root /opt/trouble-lab/exercises/06-auth/repo-token.txt

echo "192.168.56.20 backend" >> /etc/hosts
echo "192.168.56.30 busybox" >> /etc/hosts
echo "192.168.56.30 inventory-api.internal" >> /etc/hosts

install -d -m 0700 /etc/wireguard
cat >/etc/wireguard/wg0.conf <<EOF
[Interface]
Address = 10.200.0.2/24
PrivateKey = $(cat /vagrant/.lab-generated/vpn/opsbox.key)

[Peer]
PublicKey = $(cat /vagrant/.lab-generated/vpn/backend.pub)
AllowedIPs = 10.200.0.0/24
Endpoint = 192.168.56.30:51820
PersistentKeepalive = 15
EOF
chmod 600 /etc/wireguard/wg0.conf
systemctl enable --now wg-quick@wg0

ln -sfn /opt/trouble-lab/tools/releases/v2.4.8 /opt/trouble-lab/tools/releases/current

rm -f /etc/resolv.conf
cat >/etc/resolv.conf <<'EOF'
search internal
nameserver 192.168.56.99
EOF
