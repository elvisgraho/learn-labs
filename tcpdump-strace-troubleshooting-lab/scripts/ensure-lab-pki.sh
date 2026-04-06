#!/usr/bin/env bash
set -euo pipefail

shared_root="/vagrant/.lab-generated"
shared_pki="${shared_root}/pki"
lock_dir="${shared_root}/pki.lock"

mkdir -p "${shared_root}"

have_bundle() {
  [[ -f "${shared_pki}/ca.crt" ]] &&
  [[ -f "${shared_pki}/ca.key" ]] &&
  [[ -f "${shared_pki}/server.crt" ]] &&
  [[ -f "${shared_pki}/server.key" ]] &&
  [[ -f "${shared_pki}/client.crt" ]] &&
  [[ -f "${shared_pki}/client.key" ]]
}

if have_bundle; then
  exit 0
fi

while ! mkdir "${lock_dir}" 2>/dev/null; do
  sleep 1
done

cleanup() {
  rmdir "${lock_dir}" 2>/dev/null || true
}

trap cleanup EXIT

if have_bundle; then
  exit 0
fi

mkdir -p "${shared_pki}"

cat >"${shared_pki}/server-ext.cnf" <<'EOF'
subjectAltName=DNS:backend,IP:192.168.56.20
extendedKeyUsage=serverAuth
EOF

cat >"${shared_pki}/client-ext.cnf" <<'EOF'
extendedKeyUsage=clientAuth
EOF

openssl req -x509 -newkey rsa:2048 -days 3650 -nodes \
  -keyout "${shared_pki}/ca.key" \
  -out "${shared_pki}/ca.crt" \
  -subj "/CN=trouble-lab-ca" >/dev/null 2>&1

openssl req -newkey rsa:2048 -nodes \
  -keyout "${shared_pki}/server.key" \
  -out "${shared_pki}/server.csr" \
  -subj "/CN=backend" >/dev/null 2>&1

openssl x509 -req -days 3650 \
  -in "${shared_pki}/server.csr" \
  -CA "${shared_pki}/ca.crt" \
  -CAkey "${shared_pki}/ca.key" \
  -CAcreateserial \
  -out "${shared_pki}/server.crt" \
  -extfile "${shared_pki}/server-ext.cnf" >/dev/null 2>&1

openssl req -newkey rsa:2048 -nodes \
  -keyout "${shared_pki}/client.key" \
  -out "${shared_pki}/client.csr" \
  -subj "/CN=partner-check" >/dev/null 2>&1

openssl x509 -req -days 3650 \
  -in "${shared_pki}/client.csr" \
  -CA "${shared_pki}/ca.crt" \
  -CAkey "${shared_pki}/ca.key" \
  -CAcreateserial \
  -out "${shared_pki}/client.crt" \
  -extfile "${shared_pki}/client-ext.cnf" >/dev/null 2>&1

rm -f \
  "${shared_pki}/server.csr" \
  "${shared_pki}/client.csr" \
  "${shared_pki}/ca.srl" \
  "${shared_pki}/server-ext.cnf" \
  "${shared_pki}/client-ext.cnf"
