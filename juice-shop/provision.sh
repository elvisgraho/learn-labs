#!/usr/bin/env bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

echo "==> Docker"
apt-get update -qq
apt-get install -y -qq ca-certificates curl gnupg

install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
  | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
chmod a+r /etc/apt/keyrings/docker.gpg
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
  > /etc/apt/sources.list.d/docker.list
apt-get update -qq
apt-get install -y -qq docker-ce docker-ce-cli containerd.io
usermod -aG docker vagrant
systemctl enable --now docker

CACHE_DIR="/vagrant/docker-cache"

load_or_pull() {
  local image="$1"
  local archive="$2"

  if [ -f "${CACHE_DIR}/${archive}" ]; then
    echo "==> Loading ${image} from ${CACHE_DIR}/${archive}"
    docker load -i "${CACHE_DIR}/${archive}"
  else
    echo "==> Pulling ${image}"
    docker pull "${image}"
  fi
}

echo "==> Juice Shop"
load_or_pull "bkimminich/juice-shop:latest" "juice-shop.latest.tar.gz"
docker rm -f juice-shop >/dev/null 2>&1 || true
docker run -d \
  --name juice-shop \
  --restart unless-stopped \
  -p 3000:3000 \
  bkimminich/juice-shop:latest

echo "==> OWASP VulnerableApp"
load_or_pull "sasanlabs/owasp-vulnerableapp:latest" "owasp-vulnerableapp.latest.tar.gz"
docker rm -f owasp-vulnerableapp >/dev/null 2>&1 || true
docker run -d \
  --name owasp-vulnerableapp \
  --restart unless-stopped \
  -p 9090:9090 \
  sasanlabs/owasp-vulnerableapp:latest

echo "==> WebGoat"
load_or_pull "webgoat/webgoat:latest" "webgoat.latest.tar.gz"
docker rm -f webgoat >/dev/null 2>&1 || true
docker run -d \
  --name webgoat \
  --restart unless-stopped \
  -p 8080:8080 \
  -p 9091:9090 \
  webgoat/webgoat:latest

echo "==> Done"
echo "    Juice Shop:          http://0.0.0.0:3000"
echo "    OWASP VulnerableApp: http://0.0.0.0:9090/VulnerableApp"
echo "    WebGoat:             http://0.0.0.0:8080/WebGoat"
echo "    WebWolf:             http://0.0.0.0:9091/WebWolf"
