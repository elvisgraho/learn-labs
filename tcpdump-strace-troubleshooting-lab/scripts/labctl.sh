#!/usr/bin/env bash
set -euo pipefail

LAB_ROOT="/opt/trouble-lab"

usage() {
  cat <<'EOF'
Usage:
  labctl list
  labctl paths
  labctl reset network
  labctl reset crash
  labctl reset udp
  labctl reset auth
  labctl reset dns
  labctl reset exec
  labctl reset mtls
  labctl reset path
  labctl reset preload
  labctl reset attach-token
  labctl reset attach-read
  labctl reset dispatcher
  labctl reset ssh-tunnel
  labctl reset vpn
  labctl reset openvpn
  labctl reset ipsec
EOF
}

list_exercises() {
  cat <<'EOF'
01 network  order-sync fails with a vague upstream error
02 crash    render-pipeline crashes on bad input
03 mtls     partner-check fails because local mTLS key access is broken
04 triage   busybox has suspicious timer-based beacon activity
05 udp      telemetry-probe is silently dropped by collector-side UDP policy
06 auth     artifact-puller fails because local secret access is broken
07 tunnel   busybox exposes a suspicious relay to the backend API
08 dns      repo-health fails because the host resolver path drifted
09 exec     release-auditor fails on a stale helper runtime path
10 path     busybox root job resolves tar through a shadowed helper path
11 preload  busybox support helper is launched with an injected shared object
12 attach-token  busybox uploader leaks bearer auth through child exec arguments
13 attach-read   busybox backup agent rereads protected creds in a live loop
14 ssh-tunnel   busybox SSH local forward points at the wrong remote admin port
15 vpn          opsbox WireGuard peer identity drift breaks the maintenance VPN
16 linger       busybox keeps a user-level systemd service alive with linger
17 dispatcher   busybox fires a suspicious helper from a NetworkManager dispatcher hook
18 openvpn      opsbox OpenVPN control channel is up but a stale local route manifest misroutes the enclave path
19 ipsec        opsbox IKEv2 comes up but a stale local selector fragment keeps the target subnet outside the tunnel
EOF
}

show_paths() {
  cat <<EOF
Host:        $(hostname)
Lab root:    ${LAB_ROOT}
Binaries:    ${LAB_ROOT}/bin
Exercises:   ${LAB_ROOT}/exercises
Logs:        ${LAB_ROOT}/logs
EOF
}

reset_network() {
  if [[ ! -d "${LAB_ROOT}/exercises/01-network" ]]; then
    echo "network scenario is not staged on this host"
    exit 1
  fi
  install -m 0644 /vagrant/files/order-sync.env "${LAB_ROOT}/exercises/01-network/order-sync.env"
  sudo python3 - <<'PY'
from pathlib import Path

hosts = Path("/etc/hosts")
lines = hosts.read_text().splitlines()
filtered = [line for line in lines if "inventory-api.internal" not in line]
filtered.append("192.168.56.30 inventory-api.internal")
hosts.write_text("\n".join(filtered) + "\n")
PY
  echo "reset network scenario"
}

reset_crash() {
  if [[ ! -d "${LAB_ROOT}/exercises/02-crash" ]]; then
    echo "crash scenario is not staged on this host"
    exit 1
  fi
  install -m 0644 /vagrant/files/good-job.txt "${LAB_ROOT}/exercises/02-crash/jobs/good-job.txt"
  install -m 0644 /vagrant/files/bad-job.txt "${LAB_ROOT}/exercises/02-crash/jobs/bad-job.txt"
  echo "reset crash scenario"
}

reset_mtls() {
  if [[ ! -d "${LAB_ROOT}/exercises/03-mtls" ]]; then
    echo "mtls scenario is not staged on this host"
    exit 1
  fi
  install -m 0644 /vagrant/files/partner-check.env "${LAB_ROOT}/exercises/03-mtls/partner-check.env"
  sudo install -m 0600 /vagrant/.lab-generated/pki/client.key "${LAB_ROOT}/pki/client.key"
  sudo chown root:root "${LAB_ROOT}/pki/client.key"
  sudo chmod 0600 "${LAB_ROOT}/pki/client.key"
  echo "reset mtls scenario"
}

reset_udp() {
  if [[ ! -d "${LAB_ROOT}/exercises/05-udp" ]]; then
    echo "udp scenario is not staged on this host"
    exit 1
  fi
  install -m 0644 /vagrant/files/telemetry-probe.env "${LAB_ROOT}/exercises/05-udp/telemetry-probe.env"
  echo "reset udp scenario"
}

reset_auth() {
  if [[ ! -d "${LAB_ROOT}/exercises/06-auth" ]]; then
    echo "auth scenario is not staged on this host"
    exit 1
  fi
  install -m 0644 /vagrant/files/artifact-puller.conf "${LAB_ROOT}/exercises/06-auth/artifact-puller.conf"
  sudo install -m 0600 /vagrant/files/repo-token.txt "${LAB_ROOT}/exercises/06-auth/repo-token.txt"
  sudo chown root:root "${LAB_ROOT}/exercises/06-auth/repo-token.txt"
  sudo chmod 0600 "${LAB_ROOT}/exercises/06-auth/repo-token.txt"
  echo "reset auth scenario"
}

reset_dns() {
  if [[ ! -d "${LAB_ROOT}/exercises/08-dns" ]]; then
    echo "dns scenario is not staged on this host"
    exit 1
  fi
  sudo rm -f /etc/resolv.conf
  cat <<'EOF' | sudo tee /etc/resolv.conf >/dev/null
search internal
nameserver 192.168.56.99
EOF
  echo "reset dns scenario"
}

reset_exec() {
  if [[ ! -d "${LAB_ROOT}/exercises/09-exec" ]]; then
    echo "exec scenario is not staged on this host"
    exit 1
  fi
  install -m 0644 /vagrant/files/release-auditor.conf "${LAB_ROOT}/exercises/09-exec/release-auditor.conf"
  ln -sfn /opt/trouble-lab/tools/releases/v2.4.8 /opt/trouble-lab/tools/releases/current
  echo "reset exec scenario"
}

reset_path() {
  if [[ ! -d "${LAB_ROOT}/exercises/10-path" ]]; then
    echo "path scenario is not staged on this host"
    exit 1
  fi
  sudo install -m 0755 /vagrant/files/inventory-snapshot.sh /usr/local/sbin/inventory-snapshot
  sudo install -m 0755 /vagrant/files/tar-shadow /opt/ops-tools/tar
  sudo chgrp opsmaint /opt/ops-tools
  sudo chmod 0775 /opt/ops-tools
  echo "reset path scenario"
}

reset_preload() {
  if [[ ! -d "${LAB_ROOT}/exercises/11-preload" ]]; then
    echo "preload scenario is not staged on this host"
    exit 1
  fi
  sudo install -m 0644 /vagrant/files/preload-note.txt "${LAB_ROOT}/exercises/11-preload/ops-note.txt"
  sudo gcc -g -O0 -Wall -o "${LAB_ROOT}/bin/support-report" /vagrant/src/support-report.c
  sudo gcc -g -O0 -Wall -fPIC -shared -o "${LAB_ROOT}/busybox/lib/libsessiontap.so" /vagrant/src/libsessiontap.c
  cat <<'EOF' | sudo tee /etc/systemd/system/support-report.service >/dev/null
[Unit]
Description=Support Report Helper
After=network.target

[Service]
Type=oneshot
Environment=LD_PRELOAD=/opt/trouble-lab/busybox/lib/libsessiontap.so
ExecStart=/opt/trouble-lab/bin/support-report
EOF
  sudo systemctl daemon-reload
  echo "reset preload scenario"
}

reset_attach_token() {
  if [[ ! -d "${LAB_ROOT}/exercises/12-attach-token" ]]; then
    echo "attach-token scenario is not staged on this host"
    exit 1
  fi
  sudo install -m 0755 /vagrant/files/mirror-uploader.sh /usr/local/sbin/mirror-uploader
  sudo install -m 0755 /vagrant/files/mirror-submit /usr/local/libexec/mirror-submit
  sudo install -m 0644 /vagrant/files/mirror-uploader.env /etc/default/mirror-uploader
  sudo install -m 0600 /vagrant/files/mirror-api.token "${LAB_ROOT}/busybox/secrets/mirror-api.token"
  sudo chown root:root "${LAB_ROOT}/busybox/secrets/mirror-api.token"
  cat <<'EOF' | sudo tee /etc/systemd/system/mirror-uploader.service >/dev/null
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
  sudo systemctl daemon-reload
  sudo systemctl restart mirror-uploader.service
  echo "reset attach-token scenario"
}

reset_dispatcher() {
  if [[ ! -d "${LAB_ROOT}/exercises/17-dispatcher" ]]; then
    echo "dispatcher scenario is not staged on this host"
    exit 1
  fi
  install -m 0644 /vagrant/files/route-cache.env "${LAB_ROOT}/exercises/17-dispatcher/route-cache.env"
  sudo install -m 0755 /vagrant/files/route-cache-sync /usr/local/libexec/route-cache-sync
  sudo install -m 0755 /vagrant/files/nm-91-route-cache.sh /etc/NetworkManager/dispatcher.d/91-route-cache
  sudo nmcli connection down lab-net || true
  sudo nmcli connection up lab-net || true
  echo "reset dispatcher scenario"
}

reset_attach_read() {
  if [[ ! -d "${LAB_ROOT}/exercises/13-attach-read" ]]; then
    echo "attach-read scenario is not staged on this host"
    exit 1
  fi
  sudo install -m 0600 /vagrant/files/object-store-creds.env "${LAB_ROOT}/busybox/secrets/object-store.env"
  sudo chown root:root "${LAB_ROOT}/busybox/secrets/object-store.env"
  sudo gcc -g -O0 -Wall -o "${LAB_ROOT}/bin/backup-agent" /vagrant/src/backup-agent.c
  cat <<'EOF' | sudo tee /etc/systemd/system/backup-agent.service >/dev/null
[Unit]
Description=Backup Agent Credential Refresh Loop
After=network.target

[Service]
Type=simple
ExecStart=/opt/trouble-lab/bin/backup-agent
Restart=always
RestartSec=2
EOF
  sudo systemctl daemon-reload
  sudo systemctl restart backup-agent.service
  echo "reset attach-read scenario"
}

reset_ssh_tunnel() {
  if [[ ! -d "${LAB_ROOT}/exercises/14-ssh-tunnel" ]]; then
    echo "ssh-tunnel scenario is not staged on this host"
    exit 1
  fi
  sudo install -m 0600 /vagrant/files/tunnel_id_ed25519 "${LAB_ROOT}/busybox/ssh/tunnel_id_ed25519"
  sudo install -m 0644 /vagrant/files/backend-admin-tunnel.conf "${LAB_ROOT}/busybox/ssh/backend-admin-tunnel.conf"
  cat <<'EOF' | sudo tee /etc/systemd/system/backend-admin-tunnel.service >/dev/null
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
  sudo systemctl daemon-reload
  sudo systemctl restart backend-admin-tunnel.service
  echo "reset ssh-tunnel scenario"
}

reset_vpn() {
  if [[ ! -d "${LAB_ROOT}/exercises/15-vpn" ]]; then
    echo "vpn scenario is not staged on this host"
    exit 1
  fi
  cat <<EOF | sudo tee "${LAB_ROOT}/exercises/15-vpn/peer-reference.conf" >/dev/null
[Peer]
Name = backend-maintenance
PublicKey = $(cat /vagrant/.lab-generated/vpn/backend.pub)
Endpoint = 192.168.56.20:51820
AllowedIPs = 10.200.0.0/24
EOF
  sudo install -d -m 0700 /etc/wireguard
  cat <<EOF | sudo tee /etc/wireguard/wg0.conf >/dev/null
[Interface]
Address = 10.200.0.2/24
PrivateKey = $(cat /vagrant/.lab-generated/vpn/opsbox.key)

[Peer]
PublicKey = $(cat /vagrant/.lab-generated/vpn/opsbox.pub)
AllowedIPs = 10.200.0.0/24
Endpoint = 192.168.56.20:51820
PersistentKeepalive = 15
EOF
  sudo chmod 600 /etc/wireguard/wg0.conf
  sudo systemctl restart wg-quick@wg0
  echo "reset vpn scenario"
}

reset_openvpn() {
  if [[ ! -d "${LAB_ROOT}/exercises/18-openvpn" ]]; then
    echo "openvpn scenario is not staged on this host"
    exit 1
  fi
  install -m 0644 /vagrant/files/partner-admin.routes "${LAB_ROOT}/exercises/18-openvpn/partner-admin.routes"
  install -m 0644 /vagrant/files/partner-admin-routes.reference "${LAB_ROOT}/exercises/18-openvpn/partner-admin-routes.reference"
  sudo install -m 0755 /vagrant/files/partner-admin-route-apply /usr/local/libexec/partner-admin-route-apply
  cat <<'EOF' | sudo tee /etc/openvpn/client/partner-admin.conf >/dev/null
dev tun0
proto udp
remote 192.168.56.20 1194
ifconfig 10.88.14.2 10.88.14.1
secret /etc/openvpn/client/partner-admin.key
nobind
script-security 2
route-noexec
up /usr/local/libexec/partner-admin-route-apply
persist-key
persist-tun
verb 3
EOF
  sudo systemctl restart openvpn-client@partner-admin
  echo "reset openvpn scenario"
}

reset_ipsec() {
  if [[ ! -d "${LAB_ROOT}/exercises/19-ipsec" ]]; then
    echo "ipsec scenario is not staged on this host"
    exit 1
  fi
  install -m 0644 /vagrant/files/lab-ipsec-traffic.reference "${LAB_ROOT}/exercises/19-ipsec/lab-ipsec-traffic.reference"
  sudo install -d -m 0700 /etc/ipsec.d
  sudo install -m 0644 /vagrant/files/lab-ipsec-traffic.conf /etc/ipsec.d/lab-ipsec-traffic.conf
  cat <<'EOF' | sudo tee /etc/ipsec.conf >/dev/null
config setup
  uniqueids=no

include /etc/ipsec.d/*.conf
EOF
  sudo systemctl restart strongswan-starter
  echo "reset ipsec scenario"
}

command="${1:-}"

case "$command" in
  list)
    list_exercises
    ;;
  paths)
    show_paths
    ;;
  reset)
    case "${2:-}" in
      network)
        reset_network
        ;;
      crash)
        reset_crash
        ;;
      udp)
        reset_udp
        ;;
      auth)
        reset_auth
        ;;
      dns)
        reset_dns
        ;;
      exec)
        reset_exec
        ;;
      mtls)
        reset_mtls
        ;;
      path)
        reset_path
        ;;
      preload)
        reset_preload
        ;;
      attach-token)
        reset_attach_token
        ;;
      attach-read)
        reset_attach_read
        ;;
      dispatcher)
        reset_dispatcher
        ;;
      ssh-tunnel)
        reset_ssh_tunnel
        ;;
      vpn)
        reset_vpn
        ;;
      openvpn)
        reset_openvpn
        ;;
      ipsec)
        reset_ipsec
        ;;
      *)
        usage
        exit 1
        ;;
    esac
    ;;
  *)
    usage
    exit 1
    ;;
esac
