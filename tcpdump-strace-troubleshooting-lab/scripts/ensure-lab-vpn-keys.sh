#!/usr/bin/env bash
set -euo pipefail

VPN_DIR="/vagrant/.lab-generated/vpn"

mkdir -p "${VPN_DIR}"

if [[ ! -s "${VPN_DIR}/opsbox.key" || ! -s "${VPN_DIR}/opsbox.pub" ]]; then
  umask 077
  wg genkey | tee "${VPN_DIR}/opsbox.key" | wg pubkey > "${VPN_DIR}/opsbox.pub"
fi

if [[ ! -s "${VPN_DIR}/backend.key" || ! -s "${VPN_DIR}/backend.pub" ]]; then
  umask 077
  wg genkey | tee "${VPN_DIR}/backend.key" | wg pubkey > "${VPN_DIR}/backend.pub"
fi
