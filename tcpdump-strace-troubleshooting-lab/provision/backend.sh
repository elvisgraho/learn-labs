#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

# Prevent services from auto-starting with distro defaults during package install.
# We want to install first, write the lab-specific dnsmasq config, then start it.
cat >/usr/sbin/policy-rc.d <<'EOF'
#!/bin/sh
exit 101
EOF
chmod 0755 /usr/sbin/policy-rc.d

apt-get update
apt-get install -y python3 curl openssl dnsmasq openssh-server wireguard-tools openvpn strongswan strongswan-starter iproute2
rm -f /usr/sbin/policy-rc.d

bash /vagrant/scripts/ensure-lab-pki.sh
bash /vagrant/scripts/ensure-lab-vpn-keys.sh

mkdir -p /opt/trouble-lab/backend /opt/trouble-lab/logs /opt/trouble-lab/pki
cp /vagrant/files/backend_api.py /opt/trouble-lab/backend/backend_api.py
cp /vagrant/files/mtls_backend.py /opt/trouble-lab/backend/mtls_backend.py
cp /vagrant/files/beacon_collector.py /opt/trouble-lab/backend/beacon_collector.py
cp /vagrant/files/udp_telemetry_collector.py /opt/trouble-lab/backend/udp_telemetry_collector.py
cp /vagrant/files/backend_loopback_admin.py /opt/trouble-lab/backend/backend_loopback_admin.py
cp /vagrant/files/backend_vpn_admin.py /opt/trouble-lab/backend/backend_vpn_admin.py
cp /vagrant/files/backend_https_cache.py /opt/trouble-lab/backend/backend_https_cache.py
cp /vagrant/files/backend_openvpn_admin.py /opt/trouble-lab/backend/backend_openvpn_admin.py
cp /vagrant/files/backend_ipsec_admin.py /opt/trouble-lab/backend/backend_ipsec_admin.py
chmod 755 /opt/trouble-lab/backend/backend_api.py
chmod 755 /opt/trouble-lab/backend/mtls_backend.py
chmod 755 /opt/trouble-lab/backend/beacon_collector.py
chmod 755 /opt/trouble-lab/backend/udp_telemetry_collector.py
chmod 755 /opt/trouble-lab/backend/backend_loopback_admin.py
chmod 755 /opt/trouble-lab/backend/backend_vpn_admin.py
chmod 755 /opt/trouble-lab/backend/backend_https_cache.py
chmod 755 /opt/trouble-lab/backend/backend_openvpn_admin.py
chmod 755 /opt/trouble-lab/backend/backend_ipsec_admin.py
install -m 0644 /vagrant/.lab-generated/pki/ca.crt /opt/trouble-lab/pki/ca.crt
install -m 0600 /vagrant/.lab-generated/pki/server.key /opt/trouble-lab/pki/server.key
install -m 0644 /vagrant/.lab-generated/pki/server.crt /opt/trouble-lab/pki/server.crt

install -d -m 0700 /home/vagrant/.ssh
touch /home/vagrant/.ssh/authorized_keys
grep -qxF "$(cat /vagrant/files/tunnel_id_ed25519.pub)" /home/vagrant/.ssh/authorized_keys || \
  cat /vagrant/files/tunnel_id_ed25519.pub >> /home/vagrant/.ssh/authorized_keys
chown -R vagrant:vagrant /home/vagrant/.ssh
chmod 0600 /home/vagrant/.ssh/authorized_keys

install -d -m 0700 /etc/wireguard
cat >/etc/wireguard/wg0.conf <<EOF
[Interface]
Address = 10.200.0.1/24
ListenPort = 51820
PrivateKey = $(cat /vagrant/.lab-generated/vpn/backend.key)

[Peer]
PublicKey = $(cat /vagrant/.lab-generated/vpn/opsbox.pub)
AllowedIPs = 10.200.0.2/32
EOF
chmod 600 /etc/wireguard/wg0.conf

install -d -m 0700 /etc/openvpn/server
install -m 0600 /vagrant/files/openvpn-static.key /etc/openvpn/server/partner-admin.key
cat >/etc/openvpn/server/partner-admin.conf <<'EOF'
dev tun0
proto udp
port 1194
ifconfig 10.88.14.1 10.88.14.2
secret /etc/openvpn/server/partner-admin.key
persist-key
persist-tun
verb 3
EOF

cat >/etc/ipsec.conf <<'EOF'
config setup
  uniqueids=no

conn lab-ipsec
  auto=start
  keyexchange=ikev2
  authby=psk
  type=tunnel
  left=192.168.56.20
  leftid=@backend
  leftsubnet=10.77.0.0/16
  right=192.168.56.10
  rightid=@opsbox
  rightsubnet=192.168.56.10/32
  ike=aes256-sha256-modp2048!
  esp=aes256-sha256!
  dpdaction=restart
  fragmentation=yes
EOF
cat >/etc/ipsec.secrets <<'EOF'
@opsbox @backend : PSK "lab-ipsec-shared-secret"
EOF
chmod 600 /etc/ipsec.secrets

cat >/etc/dnsmasq.d/trouble-lab.conf <<'EOF'
listen-address=192.168.56.20
bind-interfaces
address=/repo.internal/192.168.56.20
EOF

systemctl restart dnsmasq
systemctl enable dnsmasq

cat >/etc/systemd/system/inventory-api.service <<'EOF'
[Unit]
Description=Troubleshooting Lab Inventory API
After=network.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 /opt/trouble-lab/backend/backend_api.py
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now inventory-api.service

cat >/etc/systemd/system/partner-mtls.service <<'EOF'
[Unit]
Description=Troubleshooting Lab Partner mTLS Service
After=network.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 /opt/trouble-lab/backend/mtls_backend.py
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF

cat >/etc/systemd/system/beacon-collector.service <<'EOF'
[Unit]
Description=Troubleshooting Lab Beacon Collector
After=network.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 /opt/trouble-lab/backend/beacon_collector.py
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF

cat >/etc/systemd/system/udp-telemetry-collector.service <<'EOF'
[Unit]
Description=Troubleshooting Lab UDP Telemetry Collector
After=network.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 /opt/trouble-lab/backend/udp_telemetry_collector.py
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF

cat >/etc/systemd/system/backend-cache-https.service <<'EOF'
[Unit]
Description=Troubleshooting Lab Backend Cache HTTPS
After=network.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 /opt/trouble-lab/backend/backend_https_cache.py
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now partner-mtls.service beacon-collector.service udp-telemetry-collector.service backend-cache-https.service

cat >/etc/systemd/system/backend-loopback-admin.service <<'EOF'
[Unit]
Description=Troubleshooting Lab Backend Loopback Admin
After=network.target ssh.service

[Service]
Type=simple
ExecStart=/usr/bin/python3 /opt/trouble-lab/backend/backend_loopback_admin.py
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF

cat >/etc/systemd/system/backend-vpn-admin.service <<'EOF'
[Unit]
Description=Troubleshooting Lab Backend VPN Admin
After=wg-quick@wg0.service
Requires=wg-quick@wg0.service

[Service]
Type=simple
ExecStart=/usr/bin/python3 /opt/trouble-lab/backend/backend_vpn_admin.py
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF

cat >/etc/systemd/system/backend-openvpn-admin.service <<'EOF'
[Unit]
Description=Troubleshooting Lab Backend OpenVPN Admin
After=openvpn-server@partner-admin.service
Requires=openvpn-server@partner-admin.service

[Service]
Type=simple
ExecStartPre=/bin/sh -c '/usr/sbin/ip addr add 10.88.14.25/32 dev lo || true'
ExecStart=/usr/bin/python3 /opt/trouble-lab/backend/backend_openvpn_admin.py
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF

cat >/etc/systemd/system/backend-ipsec-admin.service <<'EOF'
[Unit]
Description=Troubleshooting Lab Backend IPsec Admin
After=strongswan-starter.service
Requires=strongswan-starter.service

[Service]
Type=simple
ExecStartPre=/bin/sh -c '/usr/sbin/ip addr add 10.77.9.12/32 dev lo || true'
ExecStart=/usr/bin/python3 /opt/trouble-lab/backend/backend_ipsec_admin.py
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now ssh
systemctl enable --now wg-quick@wg0
systemctl enable --now openvpn-server@partner-admin
systemctl enable --now strongswan-starter
systemctl enable --now backend-loopback-admin.service backend-vpn-admin.service backend-openvpn-admin.service backend-ipsec-admin.service
